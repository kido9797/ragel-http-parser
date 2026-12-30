%%{
machine http_request;

method = 'GET' | 'POST' | 'PUT' | 'DELETE' | 'HEAD' | 'OPTIONS';
url = [a-zA-Z0-9_./?=&%]+;
version = 'HTTP/1.0' | 'HTTP/1.1';
request_line = method ' ' url ' ' version;

header_name = 'Host' | 'User-Agent' | 'Accept' | 'Content-Type' | 'Content-Length';
header_value = [^'\n']*;
header = header_name ':' ' '* header_value '\n';

main := request_line '\n' header* '\n' any*;
}%%

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "context.h"

static void copy_field(char *dest, size_t dest_size, const char *start, size_t len) {
    if (len >= dest_size) {
        len = dest_size - 1;
    }
    memcpy(dest, start, len);
    dest[len] = '\0';
}

static void store_request_line(Context *context, const char *input) {
    const char *first_space = strchr(input, ' ');
    const char *second_space;
    const char *url_start;

    if (!first_space) {
        return;
    }
    second_space = strchr(first_space + 1, ' ');
    if (!second_space) {
        return;
    }
    url_start = first_space + 1;

    copy_field(context->method, MAX_METHOD, input, (size_t)(first_space - input));
    copy_field(context->url, MAX_URL, url_start, (size_t)(second_space - url_start));
}

static void store_url_params(Context *context) {
    const char *question = strchr(context->url, '?');
    const char *url_end = context->url + strlen(context->url);
    const char *param_start;

    if (!question) {
        copy_field(context->path, MAX_PATH, context->url, strlen(context->url));
        return;
    }

    copy_field(context->path, MAX_PATH, context->url, (size_t)(question - context->url));
    param_start = question + 1;
    context->param_count = 0;

    while (param_start < url_end && context->param_count < MAX_PARAMS) {
        const char *param_end = strchr(param_start, '&');
        const char *equals;

        if (!param_end) {
            param_end = url_end;
        }
        equals = memchr(param_start, '=', (size_t)(param_end - param_start));

        if (equals) {
            copy_field(context->params[context->param_count].name, MAX_PARAM_NAME,
                       param_start, (size_t)(equals - param_start));
            copy_field(context->params[context->param_count].value, MAX_PARAM_VALUE,
                       equals + 1, (size_t)(param_end - (equals + 1)));
        } else {
            copy_field(context->params[context->param_count].name, MAX_PARAM_NAME,
                       param_start, (size_t)(param_end - param_start));
            context->params[context->param_count].value[0] = '\0';
        }

        context->param_count++;
        if (param_end == url_end) {
            break;
        }
        param_start = param_end + 1;
    }
}

static const char *store_headers(Context *context, const char *input) {
    const char *p = strchr(input, '\n');
    context->header_count = 0;

    if (!p) {
        return NULL;
    }
    p++;

    while (*p && *p != '\n' && context->header_count < MAX_HTTP_HEADERS) {
        const char *end = strchr(p, '\n');
        const char *colon;
        const char *value;
        size_t name_len;
        size_t value_len;

        if (!end) {
            return NULL;
        }
        colon = memchr(p, ':', (size_t)(end - p));
        if (!colon) {
            return NULL;
        }

        name_len = (size_t)(colon - p);
        value = colon + 1;
        while (value < end && *value == ' ') {
            value++;
        }
        value_len = (size_t)(end - value);

        if (name_len >= MAX_HEADER_NAME) {
            name_len = MAX_HEADER_NAME - 1;
        }
        if (value_len >= MAX_HEADER_VALUE) {
            value_len = MAX_HEADER_VALUE - 1;
        }

        memcpy(context->headers[context->header_count].name, p, name_len);
        context->headers[context->header_count].name[name_len] = '\0';
        memcpy(context->headers[context->header_count].value, value, value_len);
        context->headers[context->header_count].value[value_len] = '\0';

        context->header_count++;
        p = end + 1;
    }

    if (*p == '\n') {
        return p + 1;
    }
    return NULL;
}

int parse_http_request(const char *input, Context *context) {
    int cs;
    const char *p = input;
    const char *pe = input + strlen(input);
    const char *eof = pe;

    %% write data;
    %% write init;
    %% write exec;

    if (cs < http_request_first_final) {
        context->error = 1;
    } else {
        const char *body_start;
        const HttpHeader *content_length;
        size_t body_length;

        store_request_line(context, input);
        store_url_params(context);
        body_start = store_headers(context, input);
        content_length = context_get_header(context, "Content-Length");
        body_length = body_start ? strlen(body_start) : 0;
        context->version = strstr(input, "HTTP/1.1") ? 1 : 0;

        if (!body_start) {
            context->error = 1;
        } else if (content_length) {
            char *endptr;
            long value = strtol(content_length->value, &endptr, 10);

            if (endptr == content_length->value || *endptr != '\0' || value < 0 ||
                (size_t)value != body_length) {
                context->error = 1;
            }
        }

        if (!context->error) {
            memcpy(context->data, body_start, body_length);
            context->data[body_length] = '\0';
            context->data_length = body_length;
        }
    }
    return !context->error;
}

int main(void) {
    char input[8192];
    size_t length = fread(input, 1, sizeof(input) - 1, stdin);
    input[length] = '\0';

    Context context = {0};
    if (!parse_http_request(input, &context)) {
        fprintf(stderr, "Error: Invalid HTTP request.\n");
        return 1;
    }

    printf("Method: %s\n", context.method);
    printf("URL: %s\n", context.url);
    printf("Path: %s\n", context.path);
    printf("Params: %d\n", context.param_count);
    for (int i = 0; i < context.param_count; i++) {
        printf("%s: %s\n", context.params[i].name, context.params[i].value);
    }
    printf("HTTP/1.%d, %d headers\n", context.version, context.header_count);
    for (int i = 0; i < context.header_count; i++) {
        printf("%s: %s\n", context.headers[i].name, context.headers[i].value);
    }
    printf("Data length: %zu\n", context.data_length);
    if (context.data_length > 0) {
        printf("Data: %s\n", context.data);
    }
    return 0;
}
