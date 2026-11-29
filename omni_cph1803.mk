#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

$(call inherit-product, vendor/omni/config/common.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

$(call inherit-product, device/oppo/cph1803/device.mk)

PRODUCT_DEVICE := cph1803
PRODUCT_NAME := omni_cph1803
PRODUCT_BRAND := OPPO
PRODUCT_MODEL := CPH1803
PRODUCT_MANUFACTURER := OPPO