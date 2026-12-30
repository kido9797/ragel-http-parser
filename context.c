#include "context.h"
#include <stddef.h>
#include <string.h>

const HttpHeader *context_get_header(const Context *context, const char *name) {
    int i;

    for (i = 0; i < context->header_count; i++) {
        if (strcmp(context->headers[i].name, name) == 0) {
            return &context->headers[i];
        }
    }
    return NULL;
}

const HttpParam *context_get_param(const Context *context, const char *name) {
    int i;

    for (i = 0; i < context->param_count; i++) {
        if (strcmp(context->params[i].name, name) == 0) {
            return &context->params[i];
        }
    }
    return NULL;
}
