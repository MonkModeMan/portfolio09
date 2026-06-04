CC ?= gcc
CFLAGS ?= -Wall -Wextra -std=c11 -O2
TARGET = c_http_server
SRC = src/server.c

ifeq ($(OS),Windows_NT)
TARGET := c_http_server.exe
LDLIBS += -lws2_32
endif

.PHONY: all clean run

all: $(TARGET)

$(TARGET): $(SRC)
	$(CC) $(CFLAGS) -o $(TARGET) $(SRC) $(LDLIBS)

run: $(TARGET)
	./$(TARGET) 8090

clean:
	rm -f c_http_server c_http_server.exe
