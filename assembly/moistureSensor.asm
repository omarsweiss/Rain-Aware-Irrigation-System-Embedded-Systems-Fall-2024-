;moisture sensor
#include p16f877a.inc
ADLO equ 0x21
ADHI equ 0x22
tempW equ 0x23
tempSTATUS equ 0x24
org 0x00 
	goto main
org 0x04
ISR	goto ISR
main
;Initialise ADC for moisture sensor.
	bsf INTCON,GIE
	bsf INTCON,PEIE; when we put all in one file, delete duplicates of these instr
	bcf PIR1,ADIF
	movlw b'01000001'
	movwf ADCON0 ; ADCON0 configured to turn on, Fosc/8, GO/DONE' bit is 0 to give it time to charge up to signal voltage
	bsf STATUS,RP0;Bank1
	bsf PIE1,ADIE;enable 
	movlw b'00001011' ;
	movwf TRISA; PORTB Bit 0,1,3 are Analog inputs.
	movlw b'00000100'
	movwf ADCON1;ADCON1 configured, AN0,AN1,AN3, are analog, rest are digital. Left justified
	bcf STATUS,RP0;Bank0
;Initialised.
	;call delay9.8us
	bsf ADCON0,GO;Set the GO/Done' bit to start conversion after 9.8us delay, which is used to charge the capacitor to signal voltage.
	
interrupt_ADC
	movwf tempW;Context Switching
	swapf STATUS,W
	movwf tempSTATUS
	movf ADRESL,W
	movwf ADLO
	movf ADRESH,W
	movwf ADHI;Move conversion results into ADLO,ADHI
	swapf tempSTATUS,W
	movwf STATUS
	movf tempW,W;Context retrieval
	retfie
	end
;Note: Output of ADRESL,ADRESH ranges from 0-1023 (0V-5V)
;For soil humidity we care if its 0-40%(0-0110011001)
								 ;40-60%(0110011010-1001100110)
								;60% & ^(1001100111-1111111111)
;For water level (0-50mm) We care if its above or below 20mm (40%)
										;(0110011001)