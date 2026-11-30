
PHY_IF="wlp2s0"
AP_IF="ap0"
PROFILE="Virtual-Hotspot"
AP_MAC="02:35:32:81:99:98"

echo "Waiting for $PHY_IF to connect..."

for _ in $(seq 1 90); do
    if iw dev "$PHY_IF" link 2>/dev/null | grep -q "^Connected to"; then
        break
    fi
    sleep 2
done

LINK_INFO=$(iw dev "$PHY_IF" link)

if ! grep -q "^Connected to" <<< "$LINK_INFO"; then
    echo "$PHY_IF did not connect within 180 seconds."
    exit 1
fi

FREQ=$(awk '/freq:/ {printf "%d\n", $2; exit}' <<< "$LINK_INFO")

if [[ -z "$FREQ" ]]; then
    echo "Could not determine Wi-Fi frequency."
    exit 1
fi

if (( FREQ >= 2412 && FREQ <= 2472 )); then
    BAND="bg"
    CHANNEL=$(( (FREQ - 2407) / 5 ))
elif (( FREQ == 2484 )); then
    BAND="bg"
    CHANNEL=14
elif (( FREQ >= 5000 && FREQ < 5925 )); then
    BAND="a"
    CHANNEL=$(( (FREQ - 5000) / 5 ))
else
    echo "Unsupported Wi-Fi frequency: $FREQ MHz"
    exit 1
fi

echo "Host Wi-Fi frequency: $FREQ MHz"
echo "Configuring hotspot on channel $CHANNEL (band $BAND)"

if ! iw dev "$AP_IF" info >/dev/null 2>&1; then
    iw dev "$PHY_IF" interface add "$AP_IF" type managed
fi

sleep 2
nmcli device set "$AP_IF" managed no || true
ip link set "$AP_IF" down
iw dev "$AP_IF" set type __ap
ip link set "$AP_IF" address "$AP_MAC"

nmcli connection modify "$PROFILE" \
    802-11-wireless.band "$BAND" \
    802-11-wireless.channel "$CHANNEL"

nmcli device set "$AP_IF" managed yes
sleep 3

sysctl -w net.ipv4.ip_forward=1
nmcli connection up "$PROFILE" ifname "$AP_IF"

iptables -C FORWARD -i "$AP_IF" -o "$PHY_IF" \
    -s 10.42.0.0/24 -j ACCEPT 2>/dev/null ||
iptables -I FORWARD 1 -i "$AP_IF" -o "$PHY_IF" \
    -s 10.42.0.0/24 -j ACCEPT

iptables -C FORWARD -i "$PHY_IF" -o "$AP_IF" \
    -d 10.42.0.0/24 \
    -m conntrack --ctstate ESTABLISHED,RELATED \
    -j ACCEPT 2>/dev/null ||
iptables -I FORWARD 2 -i "$PHY_IF" -o "$AP_IF" \
    -d 10.42.0.0/24 \
    -m conntrack --ctstate ESTABLISHED,RELATED \
    -j ACCEPT

echo "Hotspot successfully started."
