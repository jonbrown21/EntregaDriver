#pragma once
#include <stdint.h>
typedef struct eg_connection eg_connection;
typedef struct { uint16_t product; uint8_t bus; uint8_t address; } eg_device;
int eg_devices(eg_device *out, int capacity);
eg_connection *eg_open(uint16_t product, uint8_t bus, uint8_t address, int *error);
void eg_close(eg_connection *connection);
int eg_claim(eg_connection *connection);
int eg_control(eg_connection *, uint8_t type, uint8_t request, uint16_t value, uint8_t *data, uint16_t length, unsigned timeout);
int eg_bulk(eg_connection *, uint8_t endpoint, uint8_t *data, int length, int *actual, unsigned timeout);
const char *eg_error(int code);
