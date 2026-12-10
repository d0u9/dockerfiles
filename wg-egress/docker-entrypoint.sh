#!/bin/sh
set -eu

WG_INTERFACE=wg0
WG_CONFIG=${WG_CONFIG:-/config/wg0.conf}
WG_HANDSHAKE_MAX_AGE=${WG_HANDSHAKE_MAX_AGE:-180}
RULES=/etc/wg-egress/egress.nft

die() {
    echo "wg-egress: $*" >&2
    exit 1
}

# healthcheck passes when every peer has completed a handshake within
# WG_HANDSHAKE_MAX_AGE seconds. A peer with PersistentKeepalive set
# handshakes about every two minutes while the tunnel is up.
healthcheck() {
    now=$(date +%s)
    found=
    for handshake in $(wg show "$WG_INTERFACE" latest-handshakes | cut -f2); do
        found=1
        [ "$handshake" -gt 0 ] || exit 1
        [ $((now - handshake)) -le "$WG_HANDSHAKE_MAX_AGE" ] || exit 1
    done
    [ -n "$found" ]
}

# route_allowed_ips sends each peer's AllowedIPs into the tunnel, which is
# what wg-quick would otherwise do. Only the peers' addresses are routed: the
# container's default route stays on its own network, so its own traffic and
# the forwarded traffic leave through that network, never through the tunnel.
route_allowed_ips() {
    wg show "$WG_INTERFACE" allowed-ips | cut -f2 | tr ' ' '\n' |
        while read -r prefix; do
            case "$prefix" in ''|'(none)') continue ;; esac
            ip route replace "$prefix" dev "$WG_INTERFACE"
        done
}

# publish_forwards adds one DNAT rule per WG_FORWARD entry,
# protocol:port:target-address:target-port, separated by spaces or commas.
# A connection arriving through the tunnel on that port of one of the
# container's tunnel addresses is sent to the target; egress.nft lets only
# such rewritten connections reach a private address.
publish_forwards() {
    for entry in $(echo "${WG_FORWARD:-}" | tr ',' ' '); do
        old_ifs=$IFS
        IFS=:
        set -- $entry
        IFS=$old_ifs
        [ $# -eq 4 ] || die "WG_FORWARD entry $entry is not protocol:port:address:port"
        case "$1" in tcp|udp) ;; *) die "WG_FORWARD entry $entry: protocol must be tcp or udp" ;; esac
        for address in $(echo "$WG_ADDRESS" | tr ',' ' '); do
            nft add rule inet wg-egress prerouting \
                iifname "$WG_INTERFACE" ip daddr "${address%/*}" "$1" dport "$2" \
                dnat ip to "$3:$4"
        done
    done
}

stop() {
    ip link delete "$WG_INTERFACE" 2>/dev/null || true
    nft delete table inet wg-egress 2>/dev/null || true
    exit 0
}

start() {
    [ -n "${WG_ADDRESS:-}" ] || die "WG_ADDRESS is not set"
    [ -r "$WG_CONFIG" ] || die "cannot read $WG_CONFIG"
    [ "$(cat /proc/sys/net/ipv4/ip_forward)" = 1 ] ||
        die "net.ipv4.ip_forward is 0; set it with --sysctl"

    # Rules first: nothing is forwarded before the policy is in place.
    nft -f "$RULES"
    publish_forwards

    ip link delete "$WG_INTERFACE" 2>/dev/null || true
    ip link add "$WG_INTERFACE" type wireguard ||
        die "cannot create a WireGuard interface; is the host's wireguard module loaded?"
    wg setconf "$WG_INTERFACE" "$WG_CONFIG"
    for address in $(echo "$WG_ADDRESS" | tr ',' ' '); do
        ip address add "$address" dev "$WG_INTERFACE"
    done
    ip link set "$WG_INTERFACE" mtu "${WG_MTU:-1420}" up
    route_allowed_ips

    trap stop INT TERM
    echo "wg-egress: $WG_INTERFACE is up"
    while :; do
        sleep 3600 &
        wait $! || true
    done
}

case "${1:-start}" in
    start) start ;;
    healthcheck) healthcheck ;;
    *) exec "$@" ;;
esac
