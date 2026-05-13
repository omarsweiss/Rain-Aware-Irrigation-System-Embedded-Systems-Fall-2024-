#include p16f877a.inc
org 0x00
	goto main
org 0x04
isr goto isr
main


finish goto finish
end