#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/oppo/cph1803

PRODUCT_DEVICE := cph1803
PRODUCT_NAME := omni_cph1803
PRODUCT_BRAND := OPPO
PRODUCT_MODEL := CPH1803
PRODUCT_MANUFACTURER := OPPO

PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/recovery.fstab:$(TARGET_COPY_OUT_RECOVERY)/etc/recovery.fstab