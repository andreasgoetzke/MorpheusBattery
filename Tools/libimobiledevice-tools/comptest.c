/*
 * comptest.c
 * Akkustand der Apple Watch(es), die mit einem iPhone gekoppelt sind.
 *
 * Nach dem Vorbild von comptest von nikias (https://gist.github.com/nikias/ebc6e975dc908f3741af0f789c5b1088),
 * aber ohne Warten auf ein Geräte-Ereignis und ohne dessen Absturz, wenn das iPhone nicht erreichbar ist.
 * Mehrere Watches erscheinen nacheinander, jede mit eigener Zeile „Checking watch“:
 *
 *   Checking watch <UDID>
 *   ProductType: Watch7,5
 *   DeviceName: Apple Watch
 *   BatteryCurrentCapacity: 80
 *   BatteryIsCharging: false
 *
 * Aufruf: comptest [-n] <iPhone-UDID>
 *   ohne -n: erst USB, dann WLAN; mit -n: nur WLAN.
 *
 * Lizenz: LGPL 2.1 oder neuer (wie libimobiledevice).
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <signal.h>
#include <inttypes.h>

#include <libimobiledevice/libimobiledevice.h>
#include <libimobiledevice/companion_proxy.h>
#include <plist/plist.h>

static void print_value(const char *key, plist_t value)
{
	// Der Dienst antwortet mit { Schlüssel: Wert }
	if (plist_get_node_type(value) == PLIST_DICT) {
		plist_t inner = plist_dict_get_item(value, key);
		if (!inner) return;
		value = inner;
	}
	switch (plist_get_node_type(value)) {
	case PLIST_STRING: {
		const char *s = plist_get_string_ptr(value, NULL);
		printf("%s: %s\n", key, s ? s : "");
		break;
	}
	case PLIST_INT: {
		uint64_t n = 0;
		plist_get_uint_val(value, &n);
		printf("%s: %" PRIu64 "\n", key, n);
		break;
	}
	case PLIST_BOOLEAN:
		printf("%s: %s\n", key, plist_bool_val_is_true(value) ? "true" : "false");
		break;
	case PLIST_REAL: {
		double d = 0;
		plist_get_real_val(value, &d);
		printf("%s: %.0f\n", key, d);
		break;
	}
	default:
		break;
	}
}

int main(int argc, char **argv)
{
	signal(SIGPIPE, SIG_IGN);

	int network_only = 0;
	const char *udid = NULL;
	for (int i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "-n") || !strcmp(argv[i], "--network")) network_only = 1;
		else if (!strcmp(argv[i], "-d") || !strcmp(argv[i], "--debug")) idevice_set_debug_level(1);
		else if (argv[i][0] != '-' && !udid) udid = argv[i];
		else {
			fprintf(stderr, "Usage: %s [-n] UDID\n", argv[0]);
			return 2;
		}
	}
	if (!udid) {
		fprintf(stderr, "Usage: %s [-n] UDID\n", argv[0]);
		return 2;
	}

	idevice_t device = NULL;
	enum idevice_options lookup = network_only ? IDEVICE_LOOKUP_NETWORK : (IDEVICE_LOOKUP_USBMUX | IDEVICE_LOOKUP_NETWORK);
	if (idevice_new_with_options(&device, udid, lookup) != IDEVICE_E_SUCCESS || !device) {
		fprintf(stderr, "ERROR: No device found with udid %s.\n", udid);
		return 1;
	}

	companion_proxy_client_t client = NULL;
	companion_proxy_error_t err = companion_proxy_client_start_service(device, &client, "comptest");
	if (err != COMPANION_PROXY_E_SUCCESS || !client) {
		fprintf(stderr, "ERROR: Could not start companion proxy service (%d).\n", err);
		idevice_free(device);
		return 1;
	}

	int result = 0;
	plist_t watches = NULL;
	err = companion_proxy_get_device_registry(client, &watches);
	if (err == COMPANION_PROXY_E_NO_DEVICES) {
		// Kein Fehler: An diesem iPhone ist einfach keine Watch gekoppelt
	} else if (err != COMPANION_PROXY_E_SUCCESS || !watches || plist_get_node_type(watches) != PLIST_ARRAY) {
		fprintf(stderr, "ERROR: Could not get list of watches (%d).\n", err);
		result = 1;
	} else {
		static const char *keys[] = { "ProductType", "DeviceName", "BatteryCurrentCapacity", "BatteryIsCharging" };
		for (uint32_t i = 0; i < plist_array_get_size(watches); i++) {
			plist_t node = plist_array_get_item(watches, i);
			const char *watch = plist_get_string_ptr(node, NULL);
			if (!watch) continue;
			printf("Checking watch %s\n", watch);
			for (size_t k = 0; k < sizeof(keys) / sizeof(keys[0]); k++) {
				// Der Dienst beantwortet nur eine Anfrage je Verbindung (danach SSL-Fehler): je Wert neu verbinden
				companion_proxy_client_t query = NULL;
				if (companion_proxy_client_start_service(device, &query, "comptest") != COMPANION_PROXY_E_SUCCESS || !query) continue;
				plist_t value = NULL;
				if (companion_proxy_get_value_from_registry(query, watch, keys[k], &value) == COMPANION_PROXY_E_SUCCESS && value) {
					print_value(keys[k], value);
				}
				plist_free(value);
				companion_proxy_client_free(query);
			}
		}
	}

	plist_free(watches);
	companion_proxy_client_free(client);
	idevice_free(device);
	return result;
}
