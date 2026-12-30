# Ragel HTTP 1.0/1.1 request parser

A small C example using Ragel to validate HTTP requests with HTTP/1.0 or HTTP/1.1, request URLs and parameters, basic request headers, and request data.

## Build and test

```sh
make
make test
```

## Run

Provide a complete request on stdin. Data follows the blank line after the headers:

```sh
printf 'GET /search?q=ragel&page=2 HTTP/1.1\n\n' | ./http_parser
```

Output:

```text
Method: GET
URL: /search?q=ragel&page=2
Path: /search
Params: 2
q: ragel
page: 2
HTTP/1.1, 0 headers
Data length: 0
```

Supported request headers: `Host`, `User-Agent`, `Accept`, `Content-Type`, and `Content-Length`.

## Context

`Context` stores the method, full URL, path, and query parameters. Parameters are split into `params[]` name/value pairs. Use `context_get_param(&context, "q")` to look up a parameter; it returns the matching `HttpParam` or `NULL`.

`Context` also stores each parsed header in `headers[]` with a `name` and `value`. Use `context_get_header(&context, "Host")` to look up a header.

Request data is stored in `data` and `data_length`. If `Content-Length` is present, its value must match the data length.

The parser supports `GET`, `POST`, `PUT`, `DELETE`, `HEAD`, and `OPTIONS` methods. It rejects invalid requests, unsupported headers, invalid content lengths, and other HTTP versions such as `HTTP/2.0`. Response parsing is not implemented.
