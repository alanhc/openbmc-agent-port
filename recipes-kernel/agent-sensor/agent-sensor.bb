SUMMARY = "Minimal demo platform driver for agent-assisted porting"
LICENSE = "GPL-2.0-only"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/GPL-2.0-only;md5=801f80980d171dd6425610833a22dbe6"

inherit module

SRC_URI = " \
    file://Makefile \
    file://agent-sensor.c \
"

S = "${UNPACKDIR}"

RPROVIDES:${PN} += "kernel-module-agent-sensor"
KERNEL_MODULE_AUTOLOAD += "agent-sensor"
