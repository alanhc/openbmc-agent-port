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

# OpenBMC builds systemd without kmod, so there is no systemd-modules-load to
# read modules-load.d. Load the module through systemd's modprobe@ template.
do_install:append() {
    install -d ${D}${systemd_system_unitdir}/multi-user.target.wants
    ln -s ../modprobe@.service \
        ${D}${systemd_system_unitdir}/multi-user.target.wants/modprobe@agent-sensor.service
}
FILES:${PN} += "${systemd_system_unitdir}/multi-user.target.wants"
