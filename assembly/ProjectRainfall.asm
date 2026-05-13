#include p16f877a.inc
#include p16f877a.inc
DCounter1 equ 0X21
adResultWaterLevelHigh equ 0x22								;OMAR JAMAL BUTROS ALSWEISS 0215904
adResultBasinHigh equ 0x23									;NATALI FIRAS SALMAN ALNIMRI 0215654
contextTemp equ 0x24										;SALEH IBRAHIM AWWAD ALGHOBARI 0214044
contextStatus equ 0x25
customFlags equ 0x26 ;Bit 0 is ADC_ISR_Done,
DCounter2 EQU 0X27
DCounter3 EQU 0X28
TMRCounter equ 0x29	 ;Counts each half second
SEG7DIT0 equ 0x2A
SEG7DIGIT1 equ 0x2B
DCounter15ms equ 0x2C
DCounter25ms equ 0x2D
RESET_VECTOR_ADDRESS equ 0x00 ;Intended for software reset.

	org 0x00
    goto main
	org 0x04 
	btfsc PIR1,ADIF
	goto ADC_ISR
 	btfsc PIR1,TMR1IF
	goto delay_1Second_ISR
	retfie
	
;------------------------------LOOKUPS------------------------------------
;-------------------------------------------------------------------------
LUTDIG1 ; 7 seg display for the 10's digit with range from 0 - 9 
	addwf PCL ,F 
	retlw b'01111110' ; 0 
	retlw b'00001100' ; 1 
	retlw b'10110110' ; 2 
	retlw b'10011110' ; 3  
	retlw b'11001100' ; 4 
	retlw b'11011010' ; 5 
	retlw b'11111010' ; 6 
	retlw b'00001110' ; 7 
	retlw b'11111110' ; 8 
	retlw b'11011110' ; 9
LUTDIG0 ; 7 seg display for the 1's digit with value 0 and 5  
	addwf PCL,F
	nop
	retlw b'01111110' ; 0
	retlw b'11011010' ; 5

;--------------------------------------------------------------------------

barographLUT ; for port d
	addwf PCL ,F 
	nop
	retlw b'10000000' ; 1 aka  5%
	retlw b'11000000' ; 2 aka  10%
	retlw b'11100000' ; 3 aka  15%
	retlw b'11110000' ; 4 aka  20%
	retlw b'11111000' ; 5 aka  25%
	retlw b'11111100' ; 6 aka  30%
	retlw b'11111110' ; 7 aka  35%
	retlw b'11111111' ; 8 aka  40%
	retlw b'11111111' ; 9 aka  45%
	retlw b'11111111' ; 10 aka 50%
;------------------------------------------------------------------------


main
	movlw b'01011001'
	movwf ADCON0		;Fosc/8, Channel 011 (Water level at first), Turn on ADC. do this only at the beginning since we are going to change the CHS2-0 Bits.
mainOtherIters 			;Go here every time after first iteration as to not reset the CHS2-CHS0 Bits.
	call Initialization
	call delay10us		;flag for only 1 time
	bsf ADCON0,2 		;Set GO bit to start conversion.
WAIT 
	btfsc ADCON0,2
	goto WAIT			;Wait for ADC Conversion to finish.
	call ChannelSwitch	;Switch to the next channel. Water->B1->B2
	call InitialiseTMR1

;-----------------------7_Segment&Barometer%LEDS-----------------
	call getWaterLevel	;Returns in PORTD&RC6,7
	call getMoisture 	;returns in registers SEG7DIT0,SEG7DIGIT1
	call getLedValues	;returns in PORTC0,1
display7Seg
	btfsc PORTB,0		;polling for manual interrupt ( RB0)
	goto manualIrrigation
	bsf PORTC,3			;alternating digit drives then moving the 7 Seg value to its respective digit 
	bcf PORTC,4
	movf SEG7DIT0,W
	movwf PORTB
	call delay5ms		;7 Seg switches every 5 ms 
	bcf PORTC,3
	bsf PORTC,4
	movf SEG7DIGIT1,W
	movwf PORTB
	call delay5ms
	
	movf TMRCounter,W	;checks if 1 sec has passed
	bcf STATUS,Z
	sublw d'2'
	btfss STATUS,Z
	goto display7Seg	;Keep displaying until TMR1 runs out.
	
;Go here once TMR1 Runs out
;Reinitialise for next reading
	goto mainOtherIters
	



;------------------------------------------------------------
;-----------------AD_Interrupt-------------------------------
ADC_ISR
	movf ADCON0,W
	andlw b'00011000'
	sublw d'24'
	btfss STATUS,Z 					;1= water level channel
	goto BASIN
WATER
	movwf contextTemp				;Save WREG.
	swapf STATUS,W
	movwf contextStatus				;Save STATUS.
	movf ADRESH,W
	movwf adResultWaterLevelHigh	;Save ADRESH
	swapf contextStatus,W			;context retrieval
	movwf STATUS					;Retrieved STATUS
	movf contextTemp,W 				;Retrieved WREG.
	;bsf customFlags, 0				;ADC_ISR_Done =1
	bcf PIR1,ADIF					;Clear Interrupt Flag
	retfie
;--------------
BASIN
	movwf contextTemp				;Save WREG.
	swapf STATUS,W
	movwf contextStatus				;Save STATUS.
	movf ADRESH,W
	movwf adResultBasinHigh			;Save ADRESH
	swapf contextStatus,W			;context retrieval
	movwf STATUS					;Retrieved STATUS
	movf contextTemp,W 				;Retrieved WREG.
	bsf customFlags, 0				;ADC_ISR_Done =1
	bcf PIR1,ADIF					;Clear Interrupt Flag
	retfie
;--------------------------------------------




;-------------------SWITCH_CHANNEL--------------------
ChannelSwitch				;finds out what channel we are in by subtracting ADCON0 Value and checking the Z flag. and goes to the next channel 
	;11->00->01 			;where 11 is the rainfall level , 00 , 01 are b1 , b2 respectively
	bcf STATUS,Z			
 	movf ADCON0,W			
	andlw b'00011000'		;Take only the CHS0,1   Bits.W=00011000
	sublw d'24'				
	btfss STATUS,Z
	goto testIfB2
	bcf ADCON0,3
	bcf ADCON0,4
	return
testIfB2
	bcf STATUS,Z
	movf ADCON0,W
	andlw b'00011000'
	sublw d'8'
	btfss STATUS,Z
	goto testIfB1
	bsf ADCON0,3
	bsf ADCON0,4
	return
testIfB1
	bcf STATUS,Z
	movf ADCON0,W
	andlw b'00011000'
	bsf ADCON0,3
	bcf ADCON0,4
	return
;------------------------------------------------------


;------------------Initialize_TMR1---------------------
InitialiseTMR1
	
;Initialize 0.5 Second Delay.
	movlw b'00110000'
    movwf T1CON 			;Set prescaler to 11(1:8), dont set TMR1ON (Bit 0) yet.
	movlw 0x0B
    movwf TMR1H
    movlw 0x0DC				;We initialized both registers of TMR1LOW,TMR1HIGH with 0x0BDC
    movwf TMR1L
    bsf T1CON,TMR1ON		;Turn on HW Timer
	return;.
						

;----------------------TMR1_Delay_ISR-----------------------
delay_1Second_ISR
	incf TMRCounter				;Counts each half second
	movwf contextTemp			;Save WREG.
	swapf STATUS,W
	movwf contextStatus			;Save STATUS.	;movlw b'00000010'
	movf TMRCounter,W
	sublw d'2' 	
	btfsc STATUS,Z 				;If Z flag is set it means that the whole second has passed.
	goto $+6 					;Skip 5 instructions.
	movlw 0x0B					;We reinitailise TMR1 to count another 0.5 seconds if
    movwf TMR1H
    movlw 0x0DC
    movwf TMR1L
    bsf T1CON,TMR1ON			;Turn on HW Timer.
								;We initialized both registers of TMR1LOW,TMR1HIGH with 0x0BDC
    swapf contextStatus,W		;context retrieval
	movwf STATUS				;Retrieved STATUS
	movf contextTemp,W 			;Retrieved WREG.
    bcf PIR1,TMR1IF
    retfie
;--------------------------------------------------------------------


;--------------------------INITIALIZATION----------------------------

	

Initialization				;Initialise PIE1,PIR1,INTCON,OPTION_REG,ADCON0,ADCON1,TRIS,T1CON

	clrf DCounter1
	clrf DCounter15ms
	clrf DCounter25ms
	clrf TMRCounter
	clrf STATUS
	movlw b'11001000'
	movwf INTCON			;Enables GIE, PEIE, TMR0IE, INTE, RBIE, & Clears flags.
	clrf PIR1				;Clears PIR1 flags, just in case.
	
	bsf STATUS,RP0			; BANK 1
	movlw b'00001011' 
	movwf TRISA				;PORTA AN0,AN1,AN3 Are Analog Inputs.
	movlw b'00000001'
	movwf TRISB				;7-Segment Display (RB1-RB7), RB0 is external interrupt.
	movlw b'00100100'		;RC5,RC2 Are inputs for manual irrigation
	movwf TRISC				;RC0,RC1 for LEDS(Valves), RB6,RB7 For barograph, RC3,RC4 For Digit Drives.
	movlw b'00000000'
	movwf TRISD				;All bits for barograph.
	movlw b'11010011'
	movwf OPTION_REG		;TMR0 Prescaler & PSA.
	movlw b'01000011'
	movwf PIE1				;Set ADIE,TMR1IE,TMR2IE.
	movlw b'00000100'		;PCFG Picks AN0,AN1,AN3 As analog inputs, Rest are digital.
	movwf ADCON1
	bcf STATUS, RP0			;BANK0
	return
;-----------------------------INITIALIZED--------------------------------

;------------------------------10usDELAY----------------------------
delay10us
	MOVLW 0X01
	MOVWF DCounter1
LOOP
	DECFSZ DCounter1, 1
	GOTO LOOP
	NOP
	NOP
	RETURN
;--------------------------------------------------------------------
;-----------------------------WaterLevel-------------------------------
getWaterLevel
	clrf PORTC					;Finds what voltage range were in (Quanitization), and finds its respective LUT Value
	bcf STATUS,C				;Find if its in the upper or lower half of the table (Similar to binary search).
	movf adResultWaterLevelHigh,W
	sublw d'128' 				
	btfss STATUS,C
	goto highertable
	goto lowertable
highertable
	bcf STATUS,C
	movf adResultWaterLevelHigh,W
	sublw d'154'
	btfsc STATUS,C;154-W
	goto bar154
tableHigh1
	bcf STATUS,C
	movf adResultWaterLevelHigh,W
	sublw d'179'
	btfsc STATUS,C
	goto bar179
tableHigh2
	bcf STATUS,C
	movf adResultWaterLevelHigh,W
	sublw d'205'
	btfsc STATUS,C
	goto bar205
tableHigh3
	bcf STATUS,C
	movf adResultWaterLevelHigh,W
	sublw d'230'
	btfsc STATUS,C
	goto bar230
	goto bar255
lowertable
	bcf STATUS,C
	movf adResultWaterLevelHigh,W
	sublw d'26'
	btfsc STATUS,C
	goto bar26
tableLow1
	bcf STATUS,C
	movf adResultWaterLevelHigh,W
	sublw d'51'
	btfsc STATUS,C
	goto bar51
tableLow2
	bcf STATUS,C
	movf adResultWaterLevelHigh,W
	sublw d'77'
	btfsc STATUS,C
	goto bar77
tableLow3
	bcf STATUS,C
	movf adResultWaterLevelHigh,W
	sublw d'102'
	btfsc STATUS,C
	goto bar102
	goto bar128
bar154
	movlw d'6'
	call barographLUT
	movwf PORTD
	return
bar179
	movlw d'7'
	call barographLUT
	movwf PORTD
	return
bar205
	movlw d'8'
	call barographLUT
	movwf PORTD
	return
bar230
	movlw d'9'
	call barographLUT
	movwf PORTD
	movlw d'01000000'
	movwf PORTC
	return
bar255
	movlw d'10'
	call barographLUT
	movwf PORTD
	movlw d'11000000'
	movwf PORTC
	return
bar26
	movlw d'1'
	call barographLUT
	movwf PORTD
	return
bar51
	movlw d'2'
	call barographLUT
	movwf PORTD
	return
bar77
	movlw d'3'
	call barographLUT
	movwf PORTD
	return
bar102
	movlw d'4'
	call barographLUT
	movwf PORTD
	return
bar128
	movlw d'5'
	call barographLUT
	movwf PORTD
	return
;-----------------------------------------------------------------------------
;----------------------------7SegmentDisplay----------------------------------
getMoisture						;Finds what voltage range were in (Quanitization), and finds its respective percentage in 7-Segment format from the LUT, for each digit.
	bcf STATUS,C				;Finds which half, then which quarter of the table we are in (similar to binary search)
	movf adResultBasinHigh, W	
	sublw d'128'				
	btfsc STATUS,C
	goto check64
	goto check191
check191
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'191'
	btfsc STATUS,C
	goto Q3
	goto Q4
check64
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'64'
	btfsc STATUS,C
	goto Q1
	goto Q2
Q1
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'13'
	btfsc STATUS,C
	goto N13
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'26'
	btfsc STATUS,C
	goto N26
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'38'
	btfsc STATUS,C
	goto N38
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'51'
	btfsc STATUS,C
	goto N51
	goto N64
Q2
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'77'
	btfsc STATUS,C
	goto N77
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'89'
	btfsc STATUS,C
	GOTO N89
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'102'
	btfsc STATUS,C
	GOTO N102
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'115'
	btfsc STATUS,C
	GOTO N115
	GOTO N128
Q3
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'140'
	btfsc STATUS,C
	GOTO N140
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'153'
	btfsc STATUS,C
	GOTO N153
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'166'
	btfsc STATUS,C
	GOTO N166
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'179'
	btfsc STATUS,C
	GOTO N179
	GOTO N191
Q4
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'204'
	btfsc STATUS,C
	GOTO N204
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'217'
	btfsc STATUS,C
	GOTO N217
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'230'
	btfsc STATUS,C
	GOTO N230
	bcf STATUS,C
	movf adResultBasinHigh,W
	sublw d'242'
	btfsc STATUS,C
	GOTO N242
	GOTO N255
N13
	movlw d'2' ;1=0%, 2=5% ,
	call LUTDIG0					;SEG7DIGIT0 		;SEG7DIGIT1
	movwf SEG7DIT0
	movlw d'0'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N26;10%
	movlw d'1'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'1'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N38
	movlw d'2'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'1'
	call LUTDIG1
	movwf SEG7DIGIT1
	return

N51
	movlw d'1'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'2'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
	
N64
	movlw d'2'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'2'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
	
N77
	movlw d'1'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'3'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
	
N89
	movlw d'2'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'3'
	call LUTDIG1
	movwf SEG7DIGIT1
	return

	
N102
	movlw d'1'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'4'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
	
N115
	movlw d'2'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'4'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N128
	movlw d'1'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'5'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N140
	movlw d'2'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'5'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N153
	movlw d'1'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'6'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N166
	movlw d'2'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'6'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N179
	movlw d'1'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'7'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N191
	movlw d'2'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'7'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N204
	movlw d'1'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'8'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N217
	movlw d'2'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'8'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N230
	movlw d'1'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'9'
	call LUTDIG1
	movwf SEG7DIGIT1
	return
N242
	movlw d'2'
	call LUTDIG0
	movwf SEG7DIT0
	movlw d'9'
	call LUTDIG1 
	movwf SEG7DIGIT1
	return
N255								;99% instead of 100% because two 7-segments
	movlw d'9'
	call LUTDIG1
	movwf SEG7DIT0
	movlw d'9'
	call LUTDIG1
	movwf SEG7DIGIT1
	return


getLedValues 						
	movlw b'11111100'
	andwf PORTC,F 					;Clear PORTC0 (RC0) ,PORTC1 (RC1) at first.
	movf adResultWaterLevelHigh,W 
	sublw d'102' 					;Water Level > 20mm, close both
	btfsc STATUS,C 
	goto ROW2
	movlw b'11111100'
	andwf PORTC,F 					;Clear PORTC0 (RC0) ,PORTC1 (RC1)
	return
ROW2								;Check if soil is above 60% humidity.
	movf adResultBasinHigh,W
	sublw d'153'					;if Soil Humidity >60%, close both.
	btfsc STATUS,C 
	goto ROW3
	movlw b'11111100'
	andwf PORTC,F 					;Clear PORTC0 (RC0) ,PORTC1 (RC1)
	;bcf PORTC,0
	;bcf PORTC,1
	return
ROW3
	movf adResultBasinHigh,W
	sublw d'102'
	btfsc STATUS,C ; 
	goto ROW4
	movlw b'00000010' 				; If >40 open B2 valve.
	iorwf PORTC,F
	return
ROW4
	movlw b'00000011'
	iorwf PORTC,F                   ;Last case where both valves are open.
	return
;------------------------------------5MSDElAY---------------------------------------------
delay5ms
	
	MOVLW 0X2f
	MOVWF DCounter15ms
	MOVLW 0X06
	MOVWF DCounter25ms
LOOP5ms
	DECFSZ DCounter15ms, 1
	GOTO LOOP5ms
	DECFSZ DCounter25ms, 1
	GOTO LOOP5ms
	RETURN

;---------------------------------------------------------------------
	
	;Check both rainfall&humidity.
	
;---------------------MANUAL_IRRIGATION_MODE---------------------------
manualIrrigation
	bcf PORTC,0
	bcf PORTC,1 						;0Volt output to LED.
	btfsc PORTB,0						;RB0 Check if button is depressed. if it is leave the loop (polling)
    goto manualIrrigation				
    goto RESET_VECTOR_ADDRESS           ;software reset.
	END