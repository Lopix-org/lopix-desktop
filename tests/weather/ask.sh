# One question of lopix-weather to a server of the test that has the names of the
# service: ask.sh CERTIFICATE ANSWER QUESTION. It prints how lopix-weather ended,
# what it said, and what the server was asked. Without a certificate nobody listens.
cd /tmp || exit 1
rm -f request in out
if [ "$1" != none ]; then
    mkfifo in out
    openssl s_server -accept 443 -cert "/certs/$1.pem" -key "/certs/$1.key" -quiet -naccept 1 <in >out 2>server-said &
    { while IFS= read -r -t 10 line; do line=${line%$'\r'}; [ -z "$line" ] && break; printf '%s\n' "$line" >>request; done
      [ -s request ] && cat "$2" >&3; } 3>in <out 2>/dev/null &
    for i in {1..200}; do grep -q ':01BB 0*:0000 0A' /proc/net/tcp /proc/net/tcp6 && break; sleep 0.02; done
fi
printf '%s\n' "$3" | /build/lopix-weather >told
echo "ended $?"
cat told
[ -e request ] && cat request
kill %1 %2 2>/dev/null
wait 2>/dev/null
exit 0
