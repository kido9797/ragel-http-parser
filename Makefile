CC ?= cc
CFLAGS ?= -std=c99 -Wall -Wextra

all: http_parser

http_parser: http.c context.c
	$(CC) $(CFLAGS) -o http_parser http.c context.c

http.c: http.rl
	ragel -C -o http.c http.rl

test: http_parser
	sh test.sh

clean:
	rm -f http_parser http.c
