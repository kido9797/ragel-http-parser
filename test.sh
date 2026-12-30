#!/bin/sh
set -eu
cd "$(dirname "$0")"

if [ ! -x ./http_parser ]; then
    echo "FAIL: http_parser is not built"
    exit 1
fi

check() {
    input=$1
    expected=$(printf '%b' "$2")
    actual=$(printf '%b' "$input" | ./http_parser)
    if [ "$actual" != "$expected" ]; then
        echo "FAIL: $input => $actual (expected $expected)"
        exit 1
    fi
    echo "PASS: $input => $actual"
}

reject() {
    input=$1
    if printf '%b' "$input" | ./http_parser >/dev/null 2>&1; then
        echo "FAIL: $input was accepted"
        exit 1
    fi
    echo "PASS: $input was rejected"
}

check 'GET /xxxx HTTP/1.1\n\n' 'Method: GET\nURL: /xxxx\nPath: /xxxx\nParams: 0\nHTTP/1.1, 0 headers\nData length: 0'
check 'GET /search?q=ragel&page=2 HTTP/1.1\n\n' 'Method: GET\nURL: /search?q=ragel&page=2\nPath: /search\nParams: 2\nq: ragel\npage: 2\nHTTP/1.1, 0 headers\nData length: 0'
check 'GET /xxxx HTTP/1.1\nHost: example.com\nUser-Agent: test\n\n' 'Method: GET\nURL: /xxxx\nPath: /xxxx\nParams: 0\nHTTP/1.1, 2 headers\nHost: example.com\nUser-Agent: test\nData length: 0'
check 'POST /submit HTTP/1.0\nHost: example.com\nContent-Length: 5\n\nhello' 'Method: POST\nURL: /submit\nPath: /submit\nParams: 0\nHTTP/1.0, 2 headers\nHost: example.com\nContent-Length: 5\nData length: 5\nData: hello'
check 'POST /submit HTTP/1.1\n\nhello' 'Method: POST\nURL: /submit\nPath: /submit\nParams: 0\nHTTP/1.1, 0 headers\nData length: 5\nData: hello'
reject 'POST /submit HTTP/1.1\nContent-Length: 5\n\nhell'
reject 'GET / HTTP/2.0\n\n'
reject 'GET / HTTP/1.1\nX-Test: value\n\n'
