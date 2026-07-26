---
layout: post
tags: [raspberrypi, wifi]
---
# Tales of Pi WiFi (Tales of PiFi?)

First DE, no scan results (AP was configure with primary channel 149):
`iw list` gives: 
```
...
* 5720.0 MHz [144] (disabled)
* 5745.0 MHz [149] (disabled)
* 5765.0 MHz [153] (disabled)
* 5785.0 MHz [157] (disabled)
* 5805.0 MHz [161] (disabled)
* 5825.0 MHz [165] (disabled)
```

So set wifi reg to US, but disconnection after ~1 min!?

`wpa_supplicant` log consists of following loop:
```
May 27 20:07:43 TheLongCatPi5 wpa_supplicant[1491]: wlan0: CTRL-EVENT-DISCONNECTED bssid=04:f4:1c:f5:c2:dd reason=3 locally_generated=1
May 27 20:07:43 TheLongCatPi5 wpa_supplicant[1491]: wlan0: CTRL-EVENT-REGDOM-CHANGE init=CORE type=WORLD
May 27 20:07:43 TheLongCatPi5 wpa_supplicant[1491]: wlan0: CTRL-EVENT-REGDOM-CHANGE init=USER type=COUNTRY alpha2=US
May 27 20:07:46 TheLongCatPi5 wpa_supplicant[1491]: wlan0: Trying to associate with 04:f4:1c:f5:c2:dd (SSID='TheLongCatChateau' freq=5745 MHz)
May 27 20:07:46 TheLongCatPi5 wpa_supplicant[1491]: FT: Invalid key management type (1024)
May 27 20:07:46 TheLongCatPi5 wpa_supplicant[1491]: wlan0: Associated with 04:f4:1c:f5:c2:dd
May 27 20:07:46 TheLongCatPi5 wpa_supplicant[1491]: wlan0: CTRL-EVENT-SUBNET-STATUS-UPDATE status=0
May 27 20:07:46 TheLongCatPi5 wpa_supplicant[1491]: wlan0: CTRL-EVENT-REGDOM-CHANGE init=COUNTRY_IE type=COUNTRY alpha2=DE
May 27 20:07:46 TheLongCatPi5 wpa_supplicant[1491]: wlan0: WPA: Key negotiation completed with 04:f4:1c:f5:c2:dd [PTK=CCMP GTK=CCMP]
May 27 20:07:46 TheLongCatPi5 wpa_supplicant[1491]: wlan0: CTRL-EVENT-CONNECTED - Connection to 04:f4:1c:f5:c2:dd completed [id=0 id_str=]
May 27 20:08:47 TheLongCatPi5 wpa_supplicant[1491]: wlan0: CTRL-EVENT-DISCONNECTED bssid=04:f4:1c:f5:c2:dd reason=3 locally_generated=1
```

After 2 days of troubleshooting it turns out that when connected to the AP, it automatically changes the reg to DE for compliance, however as it is disabled(?) in the reg, it fails to maintain the connection and dissociated after ~1 min. (maybe due to the internal scan interval?)

The easiest solution is to exclude channel 144 and above.

Update: After updating and rebooting `iw list` now shows the following:
```
* 5720.0 MHz [144] (13.0 dBm) (radar detection)
* 5745.0 MHz [149] (13.0 dBm)
* 5765.0 MHz [153] (13.0 dBm)
* 5785.0 MHz [157] (13.0 dBm)
* 5805.0 MHz [161] (13.0 dBm)
* 5825.0 MHz [165] (13.0 dBm)
```
However the issue still persists, could it be a bug in the WiFi driver?