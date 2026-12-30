#ifndef CONTEXT_H
#define CONTEXT_H

#include <stddef.h>

#define MAX_HTTP_HEADERS 8
#define MAX_HEADER_NAME 32
#define MAX_HEADER_VALUE 1024
#define MAX_HTTP_DATA 8192
#define MAX_METHOD 16
#define MAX_URL 1024
#define MAX_PATH 1024
#define MAX_PARAMS 8
#define MAX_PARAM_NAME 64
#define MAX_PARAM_VALUE 256

typedef struct HttpHeader {
    char name[MAX_HEADER_NAME];
    char value[MAX_HEADER_VALUE];
} HttpHeader;

typedef struct HttpParam {
    char name[MAX_PARAM_NAME];
    char value[MAX_PARAM_VALUE];
} HttpParam;

typedef struct Context {
    int version;
    int error;
    int header_count;
    HttpHeader headers[MAX_HTTP_HEADERS];
    char method[MAX_METHOD];
    char url[MAX_URL];
    char path[MAX_PATH];
    int param_count;
    HttpParam params[MAX_PARAMS];
    char data[MAX_HTTP_DATA];
    size_t data_length;
} Context;

const HttpHeader *context_get_header(const Context *context, const char *name);
const HttpParam *context_get_param(const Context *context, const char *name);

#endif
