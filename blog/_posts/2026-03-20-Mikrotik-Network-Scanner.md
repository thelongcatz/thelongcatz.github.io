---
layout: post
tags: [mikrotik, document-scanning]
---
# [WIP] Mikrotik Network Scanner – A Cloudfree Scanning Solution

**This project is still in progress! Though I guess it's more of a limbo now that I have changed to using a Raspberry Pi instead...**

To address the large number of paper documents I have received during my time in Germany, I have bought some scanners:

- EPSON Perfection V39II, a low-power budget-friendly flatbed scanner to mainly deal with non-standard (e.g. with staples) or fragile documents and photos.
- Fujitsu ScanSnap S1300i, a classic ADF scanner for the usual letters.

I have found some resources that can help me getting started to construct such a container in my Mikrotik Chateau 5G R17 (previously I had used `scanservjs` at home but that was under a standard, non-containerised Debian installation):
1. Guide for the EPSON driver: <https://github.com/daniel-tameling/HowToEpsonV39IILinux/blob/main/README.md>
2. The default container on GitHub does not contain the epkowa driver: <https://github.com/sbs20/scanservjs/issues/661>
3. This guide has an example of a custom Dockerfile: <https://sbs20.github.io/scanservjs/docs/02-docker.html>
4. Another guide: <https://syndamia.com/blog/install-drivers-for-epson-scanners/>
5. Instructions to build the container for RouterOS? <https://forum.mikrotik.com/t/docker-built-containers-wont-work-on-mikrotik/180943>
