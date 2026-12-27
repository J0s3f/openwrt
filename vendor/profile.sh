#!/bin/sh
# Writes the RT3352 profile to stdout; settings come in as INIC_* variables.
die() { echo "$*" >&2; exit 1; }

nl='
'
case "$INIC_SSID$INIC_KEY" in *"$nl"*) die "line break in SSID or key" ;; esac
len=$(printf %s "$INIC_SSID" | wc -c)
[ "$len" -ge 1 ] && [ "$len" -le 32 ] || die "SSID must have 1-32 bytes"

case "$INIC_ENCRYPTION" in
psk2)
	len=$(printf %s "$INIC_KEY" | wc -c)
	[ "$len" -ge 8 ] && [ "$len" -le 64 ] || die "key must have 8-63 characters"
	if [ "$len" = 64 ]; then
		case "$INIC_KEY" in *[!0-9a-fA-F]*) die "64 character key must be hexadecimal" ;; esac
	fi
	auth=WPA2PSK; enc=AES; key="$INIC_KEY"
	;;
none)
	auth=OPEN; enc=NONE; key=""
	;;
*)
	die "encryption must be psk2 or none"
	;;
esac

case "$INIC_COUNTRY" in
[A-Z][A-Z]) ;;
*) die "country must be a two letter code" ;;
esac
# 0: channels 1-11, 1: channels 1-13
case "$INIC_COUNTRY" in
US|CA|TW) region=0; maxch=11; rd=FCC ;;
*) region=1; maxch=13; rd=CE ;;
esac

case "$INIC_CHANNEL" in
auto) channel=0; auto=2 ;;
[1-9]|1[0-3]) channel="$INIC_CHANNEL"; auto=0 ;;
*) die "channel must be auto or 1-13" ;;
esac
[ "$channel" -le "$maxch" ] || die "channel $channel is not allowed in $INIC_COUNTRY"

case "$INIC_HTMODE" in
HT20) bw=0 ;;
HT40) bw=1 ;;
*) die "htmode must be HT20 or HT40" ;;
esac
[ "$channel" -le 4 ] && extcha=1 || extcha=0
[ "$INIC_HIDDEN" = 1 ] && hidden=1 || hidden=0
[ "$INIC_ISOLATE" = 1 ] && isolate=1 || isolate=0

cat <<EOT
#The word of "Default" must not be removed
Default
CountryRegion=$region
CountryRegionABand=7
CountryCode=$INIC_COUNTRY
ChannelGeography=2
BssidNum=1
SSID1=$INIC_SSID
WirelessMode=9
Channel=$channel
AutoChannelSelect=$auto
BasicRate=15
BeaconPeriod=100
DtimPeriod=1
TxPower=100
DisableOLBC=0
BGProtection=0
TxPreamble=0
RTSThreshold=2347
FragThreshold=2346
TxBurst=1
PktAggregate=1
WmmCapable=1
APAifsn=3;7;1;1
APCwmin=4;4;3;2
APCwmax=6;10;4;3
APTxop=0;0;94;47
APACM=0;0;0;0
BSSAifsn=3;7;2;2
BSSCwmin=4;4;3;2
BSSCwmax=10;10;4;3
BSSTxop=0;0;94;47
BSSACM=0;0;0;0
AckPolicy=0;0;0;0
APSDCapable=0
NoForwarding=$isolate
NoForwardingBTNBSSID=0
HideSSID=$hidden
ShortSlot=1
IEEE80211H=0
CarrierDetect=0
RDRegion=$rd
GreenAP=0
AuthMode=$auth
EncrypType=$enc
RekeyMethod=TIME
RekeyInterval=3600
PMKCachePeriod=10
WPAPSK1=$key
DefaultKeyID=1
HT_HTC=0
HT_RDG=0
HT_LinkAdapt=0
HT_OpMode=0
HT_MpduDensity=5
HT_EXTCHA=$extcha
HT_BW=$bw
HT_BSSCoexistence=1
HT_AutoBA=1
HT_BADecline=0
HT_AMSDU=0
HT_BAWinSize=64
HT_GI=1
HT_STBC=1
HT_MCS=33
HT_TxStream=2
HT_RxStream=2
HT_PROTECT=1
HT_DisallowTKIP=1
WscConfMode=0
WscConfStatus=2
AccessPolicy0=0
AccessControlList0=
WdsEnable=0
IEEE8021X=0
PreAuth=0
WiFiTest=0
ApCliEnable=0
RadioOn=1
IgmpSnEnable=0
ExtEEPROM=1
VLAN_ID=1
VLAN_TAG=0
VLAN_Priority=0
SwitchRemoveTag=1;1;1;1;1;0;0
EOT
