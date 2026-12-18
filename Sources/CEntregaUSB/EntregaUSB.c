#include "EntregaUSB.h"
#include "libusb.h"
#include <stdlib.h>
struct eg_connection { libusb_context *context; libusb_device_handle *handle; int claimed; };
int eg_devices(eg_device *out, int capacity) {
    libusb_context *ctx = NULL; int r = libusb_init(&ctx); if (r < 0) return r;
    libusb_device **list = NULL; ssize_t n = libusb_get_device_list(ctx, &list);
    if (n < 0) { libusb_exit(ctx); return (int)n; }
    int count = 0;
    for (ssize_t i = 0; i < n; i++) {
        struct libusb_device_descriptor d;
        if (libusb_get_device_descriptor(list[i], &d) == 0 && d.idVendor == 0x1645 &&
            (d.idProduct == 0x8083 || d.idProduct == 0x0083)) {
            if (count < capacity) out[count] = (eg_device){d.idProduct, libusb_get_bus_number(list[i]), libusb_get_device_address(list[i])};
            count++;
        }
    }
    libusb_free_device_list(list, 1); libusb_exit(ctx); return count;
}
eg_connection *eg_open(uint16_t product, uint8_t bus, uint8_t address, int *error) {
    eg_connection *c = calloc(1, sizeof(*c)); if (!c) { *error = -11; return NULL; }
    *error = libusb_init(&c->context); if (*error < 0) { free(c); return NULL; }
    libusb_device **list = NULL; ssize_t n = libusb_get_device_list(c->context, &list);
    if (n < 0) { *error = (int)n; eg_close(c); return NULL; }
    *error = LIBUSB_ERROR_NO_DEVICE;
    for (ssize_t i = 0; i < n; i++) {
        struct libusb_device_descriptor d;
        if (libusb_get_device_descriptor(list[i], &d) == 0 && d.idVendor == 0x1645 && d.idProduct == product &&
            libusb_get_bus_number(list[i]) == bus && libusb_get_device_address(list[i]) == address) {
            *error = libusb_open(list[i], &c->handle); break;
        }
    }
    libusb_free_device_list(list, 1);
    if (*error < 0) { eg_close(c); return NULL; } return c;
}
void eg_close(eg_connection *c) {
    if (!c) return;
    if (c->handle) { if (c->claimed) libusb_release_interface(c->handle, 0); libusb_close(c->handle); }
    if (c->context) libusb_exit(c->context); free(c);
}
int eg_claim(eg_connection *c) {
    int cfg = 0, r = libusb_get_configuration(c->handle, &cfg); if (r < 0) return r;
    if (cfg != 1) { r = libusb_set_configuration(c->handle, 1); if (r < 0) return r; }
    r = libusb_claim_interface(c->handle, 0); if (r < 0) return r; c->claimed = 1;
    return libusb_set_interface_alt_setting(c->handle, 0, 0);
}
int eg_control(eg_connection *c, uint8_t type, uint8_t request, uint16_t value, uint8_t *data, uint16_t length, unsigned timeout) {
    return libusb_control_transfer(c->handle, type, request, value, 0, data, length, timeout);
}
int eg_bulk(eg_connection *c, uint8_t endpoint, uint8_t *data, int length, int *actual, unsigned timeout) {
    return libusb_bulk_transfer(c->handle, endpoint, data, length, actual, timeout);
}
const char *eg_error(int code) { return libusb_error_name(code); }
