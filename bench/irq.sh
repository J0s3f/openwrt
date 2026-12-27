# runs on the router: Ethernet interrupts per second
a=$(awk '/10100000.eth/{print $2}' /proc/interrupts); sleep 4; b=$(awk '/10100000.eth/{print $2}' /proc/interrupts); echo "irq/s $(((b-a)/4))"
