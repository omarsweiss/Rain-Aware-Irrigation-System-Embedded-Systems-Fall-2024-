#define _XTAL_FREQ 4000000
#include <htc.h>
#include <pic.h>
#pragma config WDTE = OFF 

void adcInit();
char adConvert();
void testWaterLevel(char* X);
void testValves(char* waterLevel, char* B1, char* B2);
unsigned char B1 = 0;
unsigned char B2 = 0;
unsigned char waterLevel = 0;
unsigned char whynoworky = 0;


void main(void)
{
	
	adcInit(); // initialize adc and turn it on
	TRISD = 0x00;
	PORTD = 0x00;
	TRISC = 0x00;
	PORTC = 0x00;
	TRISA = 0xFF;
	TRISB = 0b00000001;
	PORTB = 0x00;
	while (1)
	{
		CHS0 = 1;   // select channel 3 (connected to water level sensor)
		CHS1 = 1;
		CHS2 = 0;
		__delay_ms(1000);
		waterLevel = adConvert(); // get adc value from channel 3
		testWaterLevel(&waterLevel);
		CHS0 = CHS1 = CHS2 = 0; // select channel 0 (connected to B1 moisture sensor)
		__delay_ms(1000);
		B1 = adConvert(); // get adc value from channel 0
		CHS0 = 1; // select channel 1 (connected to B2 moisture sensor)
		CHS1 = 0;
		CHS2 = 0;
		__delay_ms(1000);
		B2 = adConvert(); // get adc value from channel 1
		testValves(&waterLevel, &B1, &B2);
	}

}


void testValves(char* waterLevel, char * B1, char* B2)
{
	if (RB0 = 1)
	{
		RC0 = 0;
		RC1 = 0;
	}
	else
	{
		
	// B1 
		if (*waterLevel >= 102) {
			RC0 = 0; // Close B1 valve if rainfall is >= 20mm
		} else if (*B1 >= 154) {
			RC0 = 0; // Close B1 valve if soil humidity is >= 60%
		} else if (*B1 >= 102) {
			RC0 = 0; // Close B1 valve if soil humidity is >= 40% and rainfall < 20mm
		} else {
			RC0 = 1; // Open B1 valve if soil humidity < 40% and rainfall < 20mm
		}

    // B2 
		if (*waterLevel >= 102) {
			RC1 = 0; // Close B2 valve if rainfall is >= 20mm
		} else if (*B2 >= 154) {
			RC1 = 0; // Close B2 valve if soil humidity is >= 60%
		} else if (*B2 >= 102) {
			RC1 = 1; // Open B2 valve if soil humidity is >= 40% and rainfall < 20mm
		} else {
			RC1 = 1; // Open B2 valve if soil humidity < 40% and rainfall < 20mm
		}
	}
}


void testWaterLevel(char* X)
{
    if (*X < 26)    // 26 in addressh is equivalent to 5 mm
    {
        PORTD = 0b10000000;
        RC7 = 0;
        RC6 = 0;
    }
    else if (*X < 51) // 51 in adressh is equivalent to 10 mm
    {
        PORTD = 0b11000000;
        RC7 = 0;
        RC6 = 0;
    }
    else if (*X < 77) // 77 in adressh is equivalent to 15 mm
    {
        PORTD = 0b11100000;
        RC7 = 0;
        RC6 = 0;
    }
    else if (*X < 102) // 102 in adressh is equivalent to 20 mm
    {
        PORTD = 0b11110000;
        RC7 = 0;
        RC6 = 0;
    }
    else if (*X < 128) // 128 in adressh is equivalent to 25 mm
    {
        PORTD = 0b11111000;
        RC7 = 0;
        RC6 = 0;
    }
    else if (*X < 154) // 154 in adressh is equivalent to 30 mm
    {
        PORTD = 0b11111100;
        RC7 = 0;
        RC6 = 0;
    }
    else if (*X < 179) // 179 in adressh is equivalent to 35 mm
    {
        PORTD = 0b11111110;
        RC7 = 0;
        RC6 = 0;
    }
    else if (*X < 205) // 205 in adressh is equivalent to 40 mm
    {
        PORTD = 0b11111111;
        RC7 = 0;
        RC6 = 0;
    }
    else if (*X < 230) // 230 in adressh is equivalent to 45 mm
    {
        PORTD = 0b11111111; 
		whynoworky = 0b01000000;
		PORTC = whynoworky | PORTC;
    }
    else if (*X < 256) // 256 in adressh is equivalent to 50 mm
    {
        PORTD = 0b11111111;
		whynoworky = 0b11000000;
		PORTC = whynoworky | PORTC;
    }
}



char adConvert()
{
	__delay_us(10); // wait Tacq
	GO_nDONE = 1;
	while(GO_nDONE); // wait until Go bit is cleared
	return ADRESH;
}


void adcInit()
{
	ADFM = 0;
	ADCS0 = 1;
	ADCS1 = 0;
	ADCS2 = 0;
	ADIF = 0;
	PCFG0 = 0; // PCFG bits --> only AN0,AN1,AN3 are analogue channels
	PCFG1 = 0;
	PCFG2 = 1;
	PCFG3 = 0;
	ADON = 1;
}

