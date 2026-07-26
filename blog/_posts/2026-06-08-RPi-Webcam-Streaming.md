---
layout: post
tags: [raspberrypi, ffmpeg, streaming]
---
# Webcam Streaming with Raspberry Pi

This document is a collection of notes during my investigation of driving various camera modules on Raspberry Pis.

## Modernisation efforts
Originally, Raspberry Pi uses the MMAL interface to drive the camera modules ([reference](https://scanlines.xyz/t/rpi-high-quality-camera/73/6)). However, since Bookworm there has been efforts to modernise the camera stack to use the in-kernel V4L2 (Video4Linux 2) interface instead, `libcamera` is the product of such efforts. To maintain compatibility with older software that are not `libcamera`-aware, `libcamerify` is used to convert the `libcamera` calls into regular V4L2 calls.

One such example is the use of `motionEye` in DietPi (see [this comment](https://github.com/motioneye-project/motioneye/issues/3168#issuecomment-3017033404)). Do note that as of June 2026, the installation script has yet to modify the systemd execution parameters, so modification in the comment is required.

## Warning for 32-bit Pis
Stock `libcamerify` for armv6 has a strange bug where the ioctl's did not get properly translated: [#333](https://github.com/raspberrypi/libcamera/issues/333). Maybe it's a regression from [this discussion](https://github.com/Motion-Project/motion/discussions/1636)???

Looks like [`MediaMTX`](https://mediamtx.org/docs/publish/raspberry-pi-cameras) is a viable alternative that avoids the use of `libcamerify`? Also it looks like [it works fine with RPi 3B](https://james-batchelor.com/index.html%3Fp=915.html).

## Generic UVC Webcam
Recently we have acquired a digital microscope to monitor the cutting process on our wire saw. Rather interestingly, it also comes with a couple of USB-A ports for HID, mass storage, and USB Video Class (UVC) interface (which honestly is quite dodgy and [not compliant to the USB specs](https://electronics.stackexchange.com/a/444287))!

I have confirmed that the UVC interface works with V4L2 and should be readily used for streaming purposes, however [the kernel splits the video dev nodes into two, presumably for metadata purposes](https://unix.stackexchange.com/a/539573). 
```
# v4l2-ctl --list-devices
...
UvcCamera: YW5109 (usb-20980000.usb-1.3):
        /dev/video0
        /dev/video1
        /dev/media4

# udevadm info /dev/video0
...
E: SUBSYSTEM=video4linux
E: ID_BUS=usb
E: ID_MODEL=UvcCamera
E: ID_MODEL_ENC=UvcCamera
E: ID_MODEL_ID=4321
E: ID_SERIAL=Huawei_UvcCamera_12345678
E: ID_SERIAL_SHORT=12345678
E: ID_VENDOR=Huawei
E: ID_VENDOR_ENC=Huawei
E: ID_VENDOR_ID=12d1
E: ID_REVISION=0419
E: ID_TYPE=video
E: ID_USB_MODEL=UvcCamera
E: ID_USB_MODEL_ENC=UvcCamera
E: ID_USB_MODEL_ID=4321
E: ID_USB_SERIAL=Huawei_UvcCamera_12345678
E: DEVLINKS=/dev/v4l/by-id/usb-Huawei_UvcCamera_12345678-video-index0
...
```

Thankfully the nodes can be referred by the USB identifier of the microscope, the next step is to figure out the video pipeline over `ffmpeg` ([reference for mjpeg capture to minimise CPU usage](https://stegard.net/2021/07/capture-images-from-a-webcam-using-ffmpeg/)).