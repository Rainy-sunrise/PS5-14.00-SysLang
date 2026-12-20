/*
 * Minimal link stub for PS5's libSceShellUIUtil.sprx.
 *
 * ps5-payload-sdk ships stubs for many firmware SPRX libraries, but not for
 * libSceShellUIUtil. syslang links against it (-lSceShellUIUtil) for:
 *   sceShellUIUtilInitialize
 *   sceShellUIUtilLaunchByUri
 * The bodies here are never executed; at runtime the SDK crt resolves the
 * imports from the on-console libSceShellUIUtil.sprx using the SONAME and the
 * symbol-name NID (sceShellUIUtilInitialize=-htpXyfaKlM,
 * sceShellUIUtilLaunchByUri=Ni6j+eh9Hlk).
 */
int sceShellUIUtilInitialize(void) { return 0; }
int sceShellUIUtilLaunchByUri(const char *uri, void *param) { (void)uri; (void)param; return 0; }
