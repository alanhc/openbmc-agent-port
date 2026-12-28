FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI:append:evb-ast2600 = " \
    file://0001-ARM-dts-aspeed-ast2600-evb-add-agent-sensor.patch \
    file://agent-sensor.cfg \
"
