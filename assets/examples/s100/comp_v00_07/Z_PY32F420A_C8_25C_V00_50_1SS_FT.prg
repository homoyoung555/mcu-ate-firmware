////////////////////////////////////////////////////////////////////////////////////////////////
// chip package	list (The frist type is designed for maximum packgeing)	
// Test items requiring special handling  ----- Find this string ----- special_mark
//
// 1.LQFP 64 : 	Y_PY32F420AR1BTH_25C_V00_50_8SS100_FT.PJ
// 2.LQFP 48 : 	L_PY32F420AC2CT7_25C_V00_50_8SS100_FT.PJ
// 3.LQFP 48 : 	L_PY32F420AC1CT7_25C_V00_50_8SS100_FT.PJ
////////////////////////////////////////////////////////////////////////////////////////////////

@@HISTORY
	REVISION =V01_00; 
	DATE     =2026/4/10;
	ENG_NAME =LJY;
	DESCRIPTION  
	PY32F420V1A            
	END_DESCRIPTION
@@END_HISTORY


#include <time.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

#define MAX_SITE 8

int BIT[24];
int I,J,K;
int TEMP;
int TRIM_DIGIT;
int T_SOCKET;
int main_data[512][256];

//test condition
int CP_VERNO= 0x01;
int CP1_VERSION= 0x00;
int CP2_VERSION= 0x50;
int PROJECT_NAME= 104;
int PROJECT_VERSION= 0x1A;
int TESTING_HOUSE_ID = 'L';

double _C_VCC_2P7V = 2.7;
double _C_VCC_PDR_MIN = 2.19;
double _C_VCC_PDR_TAR = 2.25;
double _C_VCC_PDR_MAX = 2.31;


double _C_VCC_MIN = 2.7;
double _C_VCC_TYP = 3.3;
double _C_VCC_MAX = 5.5;

double _C_VTE_BAKE_VOLTAGE = -0.05;
double _C_VTP_BAKE_VOLTAGE = 0.05;

double _C_VTE_VOLTAGE = -0.1;//-0.25
double _C_VTP_VOLTAGE = 0.30;//0.45

double _C_VPOSE_TAR = 1.4;
double _C_VNEGE_TAR = -1.8;
double _C_VPOSP_TAR = 1.4;
double _C_VNEGP_TAR = -1.65;

char WAFERID[32], LOT_ID[32] ;
int WAFER_SLOT;
int LOAD_ID_FLAG;

int X_CO[MAX_SITE],Y_CO[MAX_SITE];

double D_DATA[MAX_SITE];
double S_DATA[MAX_SITE];

//trim0
int REG_FLASH_OP0[MAX_SITE],REG_FLASH_OP1[MAX_SITE],REG_FLASH_OP2[MAX_SITE],REG_FLASH_OP3[MAX_SITE];
int REG_FLASH_OP4[MAX_SITE],REG_FLASH_OP5[MAX_SITE],REG_FLASH_OP6[MAX_SITE],REG_FLASH_OP7[MAX_SITE];
int REG_FLASH_OPVR0[MAX_SITE],REG_FLASH_OPVR1[MAX_SITE],REG_FLASH_OPVR2[MAX_SITE],REG_FLASH_OPVR3[MAX_SITE];
int REG_FLASH_OPVR4[MAX_SITE],REG_FLASH_OPVR5[MAX_SITE];

int HSI_8M_DAC_FINAL[MAX_SITE],HSI_16M_DAC_FINAL[MAX_SITE],HSI_24M_DAC_FINAL[MAX_SITE],HSI_48M_DAC_FINAL[MAX_SITE];
int DAC_DAC_FINAL[MAX_SITE];

//trim1
int REG_PMU_TRIM0[MAX_SITE],REG_PMU_TRIM1[MAX_SITE],REG_PMU_TRIM2[MAX_SITE],REG_PMU_TRIM3[MAX_SITE];
int REG_CLK_TRIM0[MAX_SITE],REG_CLK_TRIM1[MAX_SITE],REG_CLK_TRIM2[MAX_SITE],REG_ANA_IP_TRIM0[MAX_SITE];
int REG_ANA_IP_TRIM1[MAX_SITE],REG_ANA_MUX_TRIM0[MAX_SITE],REG_ANA_MUX_TRIM1[MAX_SITE],REG_ANA_MUX_TRIM2[MAX_SITE];
int REG_ANA_MUX_TRIM3[MAX_SITE],REG_ANA_MUX_TRIM4[MAX_SITE],REG_ANA_MUX_TRIM5[MAX_SITE];
int VREFBUF1P024_DAC_FINAL[MAX_SITE],VREFBUF2P048_DAC_FINAL[MAX_SITE],VREFBUF2P5_DAC_FINAL[MAX_SITE],VREFBUF2P9_DAC_FINAL[MAX_SITE];
int VREFBUF4P096_DAC_FINAL[MAX_SITE],PDR_DAC_FINAL[MAX_SITE];

//factory23
int REG_REDRA_CFG0[MAX_SITE],REG_REDRA_CFG1[MAX_SITE],REG_REDRA_CFG2[MAX_SITE],REG_REDRA_CFG3[MAX_SITE];
int REG_REDRA_CFG4[MAX_SITE],REG_REDRA_CFG5[MAX_SITE],REG_REDRA_CFG6[MAX_SITE],REG_REDRA_CFG7[MAX_SITE];


//uid
int REG_HSI_8M_TRIM[MAX_SITE],REG_HSI_16M_TRIM[MAX_SITE],REG_HSI_24M_TRIM[MAX_SITE],REG_HSI_48M_TRIM[MAX_SITE];
int VREFINT_W[MAX_SITE],TS_30C_W[MAX_SITE],VREFBUF1P024_W[MAX_SITE],VREFBUF2P048_W[MAX_SITE];
int VREFBUF2P5_W[MAX_SITE],VREFBUF2P9_W[MAX_SITE],VREFBUF4P096_W[MAX_SITE],TS_125C_W[MAX_SITE];

//pump dac write variable
int VREF0P8_ABS_DAC_FINAL[MAX_SITE],IREF1U_DAC_FINAL[MAX_SITE],ISA_DAC_FINAL[MAX_SITE],VPOSE_DAC_FINAL[MAX_SITE];
int VNEGE_DAC_FINAL[MAX_SITE],VPOSP_DAC_FINAL[MAX_SITE],VNEGP_DAC_FINAL[MAX_SITE],IHVPL_DAC_FINAL[MAX_SITE];
int VBL_DAC_FINAL[MAX_SITE],ADC1_IREF_DAC_FINAL[MAX_SITE],ADC2_IREF_DAC_FINAL[MAX_SITE];
int VCSL_DAC_FINAL[MAX_SITE],VNEG2_DAC_FINAL[MAX_SITE];

//UID read variable
unsigned int REG_UID_0[MAX_SITE],REG_UID_1[MAX_SITE],REG_UID_2[MAX_SITE],REG_UID_3[MAX_SITE];
unsigned int REG_CPID[MAX_SITE],REG_CPVER[MAX_SITE],REG_CP3ID[MAX_SITE],REG_VREFINT[MAX_SITE];
unsigned int REG_VREFBUF_1024[MAX_SITE],REG_VREFBUF_1500[MAX_SITE],REG_VREFBUF_2048[MAX_SITE],REG_VREFBUF_2500[MAX_SITE],REG_VREFBUF_2900[MAX_SITE];
unsigned int REG_PROJECT[MAX_SITE],CP_HSI_8M_VALUE[MAX_SITE],REG_TS_185C[MAX_SITE],REG_TS_125C[MAX_SITE];
unsigned int HSI8M_H_W[MAX_SITE],HSI8M_L_W[MAX_SITE];


//trim dac print variable
char _C_HSI_8M_LOG_MSG[64],_C_HSI_16M_LOG_MSG[64],_C_HSI_24M_LOG_MSG[64],_C_HSI_48M_LOG_MSG[64];
char _C_LOG_MSG_ADC1[128]={0};
char _C_LOG_MSG_ADC2[128]={0};
char _C_LOG_MSG_ADC1_DUL[128]={0};
char _C_LOG_MSG_ADC2_DUL[128]={0};
char _C_LOG_MSG_ADC_DIFF[128]={0};
char _C_LOG_MSG_ADC_VREF[128]={0};

char chanl_ADC1_item[22][16]={"PD10","PC13","PC14","PC15","PA0","PA7","PC2","PC3","PA1","PA2","PA5","PA6","PB0","PB1","OPA1","OPA2","OPA3","OPA4","BUFOUT","1/3VCC","DAC","VREFINT"};
int chanl_ADC1_num[22]={0x4A,0x3D,0x3E,0x3F,0x10,0x17,0x32,0x33,0x11,0x12,0x15,0x16,0x20,0x21,0x32,0x11,0x15,0x20,0x00,0x00,0x00,0x00};
int _C_ADC1_limit_up[22]={404,653,1273,1894,2514,3135,3756,901,1521,1770,2266,2018,2887,3507,3788,1553,2298,2919,1553,1429,2112,1553};
int _C_ADC1_limit_down[22]={340,589,1209,1830,2450,3071,3692,837,1457,1706,2202,1954,2823,3443,3660,1425,2170,2791,1425,1301,1984,1425};

char chanl_ADC2_item[22][16]={"PD10","PC13","PC14","PC15","PB2","PA10","PC0","PC1","PA3","PD4","PD5","PA4","PC4","PC5","OPA1","OPA2","OPA3","OPA4","BUFOUT","1/3VCC","DAC","VREFINT"};
int chanl_ADC2_num[22]={0x4A,0x3D,0x3E,0x3F,0x22,0x1A,0x30,0x31,0x13,0x44,0x45,0x14,0x34,0x35,0x32,0x11,0x15,0x20,0x00,0x00,0x00,0x00};
int _C_ADC2_limit_up[22]={404,653,1273,1894,2514,3135,3756,901,1521,1770,2266,2018,2887,3507,3788,1553,2298,2919,1553,1429,2112,1553};
int _C_ADC2_limit_down[22]={340,589,1209,1830,2450,3071,3692,837,1457,1706,2202,1954,2823,3443,3660,1425,2170,2791,1425,1301,1984,1425};


int PINA_MAX = 0xFFFF;
int PINB_MAX = 0xFFFF;
int PINC_MAX = 0xFFFF;
int PIND_MAX = 0xFFFF;
int PINE_MAX = 0xFFFF;
int PINF_MAX = 0xFFFF;

int pin_check = 0;

// PCD009_ADC_ADD_V01_00_GLOBALS_BEGIN
char _C_LOG_MSG_ADC_DUAL_ADD[128]={0};
char _C_LOG_MSG_ADC_DIFF_ADD[128]={0};
char _C_ADC_DUAL_A1_pin[14][8]={"PD10","PC13","PC14","PC15","PA0","PA7","PC2","PC3","PA1","PA2","PA5","PA6","PB0","PB1"};
int _C_ADC_DUAL_A1_pin_num[14]={0x4a,0x3d,0x3e,0x3f,0x10,0x17,0x32,0x33,0x11,0x12,0x15,0x16,0x20,0x21};
int _C_ADC_DUAL_A1_low[14]={202,451,1071,1692,2312,2933,3554,699,1319,1568,2064,1816,2685,3305};
int _C_ADC_DUAL_A1_high[14]={542,791,1411,2032,2652,3273,3894,1039,1659,1908,2404,2156,3025,3645};
char _C_ADC_DUAL_A2_pin[14][8]={"PD10","PC13","PC14","PC15","PB2","PB10","PC0","PC1","PA3","PD4","PD5","PA4","PC4","PC5"};
int _C_ADC_DUAL_A2_pin_num[14]={0x4a,0x3d,0x3e,0x3f,0x22,0x2a,0x30,0x31,0x13,0x44,0x45,0x14,0x34,0x35};
int _C_ADC_DUAL_A2_low[14]={202,451,1071,1692,2312,2933,3554,699,1319,1568,2064,1816,2685,3305};
int _C_ADC_DUAL_A2_high[14]={542,791,1411,2032,2652,3273,3894,1039,1659,1908,2404,2156,3025,3645};
int _C_ADC_DIFF_low[2]={1878,2685};
int _C_ADC_DIFF_high[2]={2218,3025};
// PCD009_ADC_ADD_V01_00_GLOBALS_END

@@UNBOOKING

	OTP_test;
	NM_Data_Read;
  
@@END_UNBOOKING


// 电压为评审示例；按你的FT条件修改，并在现场加入TS_COMP100后，将两个标志置1。
int _C_COMP_VOLTAGES_EDITED=0;
int _C_COMP_TIMING_READY=0;
double _C_COMP_VOH=1.815;
double _C_COMP_VOL=1.485;

@@START_UP
   IO_SET_DUT_BOARD_POWER(ON,5V_USER_POWER);
   WAIT(3ms); 
   
   blSoftwareBin=1;
  
   LOGIC_SET_DRV_LEVEL(IO_ALLPINS, 0.0V, 0.0V, 0.0V, VR1); 
   LOGIC_SET_CMP_LEVEL(IO_ALLPINS, 0.0V, 0.0V, VR1);
   WAIT(20MS);
   //LOGIC_SET_OPTIMIZE(PPMU=ON,DPS=TURBO); 
   for(int item=0;item<22;item++)
   {
		sprintf(_C_LOG_MSG_ADC1,"ADC_MEAN_%s_Verify",chanl_ADC1_item[item]);
		SET_CSV_LOG_ALIAS(LOG_ALIAS=_C_LOG_MSG_ADC1, DOWN_LIMIT=_C_ADC1_limit_down[item],UP_LIMIT=_C_ADC1_limit_up[item], LOG_UNIT=NA);
		sprintf(_C_LOG_MSG_ADC2,"ADC_MEAN_%s_Verify",chanl_ADC2_item[item]);
		SET_CSV_LOG_ALIAS(LOG_ALIAS=_C_LOG_MSG_ADC2, DOWN_LIMIT=_C_ADC2_limit_down[item],UP_LIMIT=_C_ADC2_limit_up[item], LOG_UNIT=NA);
   }



    // PCD009_ADC_ADD_V01_00_LOG_BEGIN
    for(int adc_add_ch=0;adc_add_ch<14;adc_add_ch++)
    {
        sprintf(_C_LOG_MSG_ADC_DUAL_ADD,"ADC_DUAL_A1_CH%d_%s_Verify",adc_add_ch,_C_ADC_DUAL_A1_pin[adc_add_ch]);
        SET_CSV_LOG_ALIAS(LOG_ALIAS=_C_LOG_MSG_ADC_DUAL_ADD,DOWN_LIMIT=_C_ADC_DUAL_A1_low[adc_add_ch],UP_LIMIT=_C_ADC_DUAL_A1_high[adc_add_ch],LOG_UNIT=NA);
        sprintf(_C_LOG_MSG_ADC_DUAL_ADD,"ADC_DUAL_A2_CH%d_%s_Verify",adc_add_ch,_C_ADC_DUAL_A2_pin[adc_add_ch]);
        SET_CSV_LOG_ALIAS(LOG_ALIAS=_C_LOG_MSG_ADC_DUAL_ADD,DOWN_LIMIT=_C_ADC_DUAL_A2_low[adc_add_ch],UP_LIMIT=_C_ADC_DUAL_A2_high[adc_add_ch],LOG_UNIT=NA);
    }
    SET_CSV_LOG_ALIAS(LOG_ALIAS="ADC_DIFF_A1_PC3_PA1_Verify",DOWN_LIMIT=1878,UP_LIMIT=2218,LOG_UNIT=NA);
    SET_CSV_LOG_ALIAS(LOG_ALIAS="ADC_DIFF_A2_PD4_PD5_Verify",DOWN_LIMIT=2685,UP_LIMIT=3025,LOG_UNIT=NA);
    // PCD009_ADC_ADD_V01_00_LOG_END

    SET_CSV_LOG_ALIAS(LOG_ALIAS="COMP_SETTING_NOT_READY",DOWN_LIMIT=0,UP_LIMIT=0,LOG_UNIT=NA);
    SET_CSV_LOG_ALIAS(LOG_ALIAS="COMP4_REF_V",DOWN_LIMIT=1.600,UP_LIMIT=1.700,LOG_UNIT=V);
@@END_START_UP 

@@MACRO write_pat_temp_arry(int* a)
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a[T_SOCKET];
	}

@@END_MACRO 

@@MACRO write_pat_temp_fixed(int a)
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a;
	}

@@END_MACRO 

@@MACRO Bitwise_not_arry(int* a)
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a[T_SOCKET]^0xFFFF;
	}

@@END_MACRO 

@@MACRO Bitwise_not_fixed(int a)
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a^0xFFFF;
	}

@@END_MACRO 

@@MACRO Clear_GB()
	for(I=0;I<64;I++)
	{
      for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
		{
   			GB[I+T_SOCKET*64]=0;
		}
	}

@@END_MACRO 

@@MACRO write_pat_temp_long(unsigned int* a)

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a[T_SOCKET];
	}

@@END_MACRO 

@@MACRO uid_div4(unsigned int* a,double* s,double* d,int cyc)
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		if(cyc==4)
		{
			GB[1+T_SOCKET*64]=0;
			GB[1+T_SOCKET*64]=(a[T_SOCKET]&0xFF000000)>>24;
			S_DATA[T_SOCKET]+=(a[T_SOCKET]&0xFF000000)>>24;
			
			GB[2+T_SOCKET*64]=0;
			GB[2+T_SOCKET*64]=(a[T_SOCKET]&0x00FF0000)>>16;
			S_DATA[T_SOCKET]+=(a[T_SOCKET]&0x00FF0000)>>16;
			
			GB[3+T_SOCKET*64]=0;
			GB[3+T_SOCKET*64]=(a[T_SOCKET]&0x0000FF00)>>8;
			S_DATA[T_SOCKET]+=(a[T_SOCKET]&0x0000FF00)>>8;
			
			GB[4+T_SOCKET*64]=0;
			GB[4+T_SOCKET*64]=(a[T_SOCKET]&0x000000FF)>>0;
			S_DATA[T_SOCKET]+=(a[T_SOCKET]&0x000000FF)>>0;
			
			//GB[16+T_SOCKET*64]=S_DATA-D_DATA;
			//D_DATA = S_DATA;
		}
		else if(cyc==3)
		{
			GB[1+T_SOCKET*64]=0;
			GB[1+T_SOCKET*64]=(a[T_SOCKET]&0xFF000000)>>24;
			S_DATA[T_SOCKET]+=(a[T_SOCKET]&0xFF000000)>>24;
			
			GB[2+T_SOCKET*64]=0;
			GB[2+T_SOCKET*64]=(a[T_SOCKET]&0x00FF0000)>>16;
			S_DATA[T_SOCKET]+=(a[T_SOCKET]&0x00FF0000)>>16;
			
			GB[3+T_SOCKET*64]=0;
			GB[3+T_SOCKET*64]=(a[T_SOCKET]&0x0000FF00)>>8;
			S_DATA[T_SOCKET]+=(a[T_SOCKET]&0x0000FF00)>>8;

			GB[16+T_SOCKET*64]=abs(S_DATA[T_SOCKET]-D_DATA[T_SOCKET]);
			D_DATA[T_SOCKET] = S_DATA[T_SOCKET];
			GB[17+T_SOCKET*64]=((a[T_SOCKET]&0xFF000000)>>24)+((a[T_SOCKET]&0x00FF0000)>>16)+((a[T_SOCKET]&0x0000FF00)>>8); 	
		}
	}

@@END_MACRO 

@@MACRO test_start()
   CALL_MACRO Clear_GB();
   CLEAR_ALLSITE_MARKNO();

   for(I=0;I<MAX_SITE;I++)
   {
      X_CO[I]=Sys_ProberX[I];
      Y_CO[I]=Sys_ProberY[I];
   }

   //Y_CO[0]=100;

@@END_MACRO 

@@MACRO POWER_ON(double _C_vccVolt)

	IO_CLOSE_USER_RELAY(NULL,WAIT=1MS);
	WAIT(3MS);
	LOGIC_FORCE_DPS(VCCA, 0.0V, 200MA, I7, WAIT=0.5MS);
	LOGIC_FORCE_DPS(VCC, 0.0V, 200MA, I7, WAIT=0.5MS);
	WAIT(5MS);
	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCC,ON,WAIT=1.0MS);
	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCCA,ON,WAIT=1.0MS);
	WAIT(5MS);

	LOGIC_FORCE_DPS(VCC, _C_vccVolt, 200MA, I7, WAIT=0.5MS);
	LOGIC_FORCE_DPS(VCCA, _C_vccVolt, 200MA, I7, WAIT=0.5MS);
	WAIT(5MS);

	LOGIC_CLOSE_PE_RELAY(IO_ALLPINS,WAIT=3MS);
	WAIT(10MS);	
	LOGIC_SET_DRV_LEVEL(IO_ALLPINS, _C_vccVolt, 0.0V, 0.0V, VR1);
	LOGIC_SET_CMP_LEVEL(IO_ALLPINS,_C_vccVolt*0.55,_C_vccVolt*0.45,VR1);
	LOGIC_SET_DRV_LEVEL(TP, _C_vccVolt, 0.0V, 0.0V, VR1);
	LOGIC_SET_CMP_LEVEL(TP,0.8,0.3,VR1);
	WAIT(10MS);

@@END_MACRO 

@@MACRO POWER_ON_VIHVIL(double _C_vccVolt)

	LOGIC_FORCE_DPS(VCCA, 0.0V, 200MA, I7, WAIT=1.0MS);
	LOGIC_FORCE_DPS(VCC, 0.0V, 200MA, I7, WAIT=1.0MS);

	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCC,ON,WAIT=1.0MS);
	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCCA,ON,WAIT=1.0MS);

	LOGIC_FORCE_DPS(VCC, _C_vccVolt, 200MA, I7, WAIT=1.0MS);
	LOGIC_FORCE_DPS(VCCA, _C_vccVolt, 200MA, I7, WAIT=1.0MS);

	LOGIC_CLOSE_PE_RELAY(IO_ALLPINS,WAIT=3MS);

	LOGIC_SET_DRV_LEVEL(IO_ALLPINS, _C_vccVolt, 0.0V, 0.0V, VR1);
	LOGIC_SET_CMP_LEVEL(IO_ALLPINS,_C_vccVolt*0.55,_C_vccVolt*0.45,VR1);
	LOGIC_SET_DRV_LEVEL(TP, _C_vccVolt, 0.0V, 0.0V, VR1);
	LOGIC_SET_CMP_LEVEL(TP,0.8,0.3,VR1);
	WAIT(10MS);

@@END_MACRO 


@@MACRO POWER_VREFBUF_ON(double _C_vccVolt)

	IO_CLOSE_USER_RELAY("UR_VREF",WAIT=1MS);		

	WAIT(10MS);

	//IO_CLOSE_USER_RELAY(NULL,WAIT=1MS);
	//WAIT(3MS);
	LOGIC_FORCE_DPS(VCCA, 0.0V, 200MA, I7, WAIT=1.0MS);
	LOGIC_FORCE_DPS(VCC, 0.0V, 200MA, I7, WAIT=1.0MS);

	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCC,ON,WAIT=1.0MS);
	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCCA,ON,WAIT=1.0MS);


	LOGIC_FORCE_DPS(VCC, _C_vccVolt, 200MA, I7, WAIT=1.0MS);
	LOGIC_FORCE_DPS(VCCA, _C_vccVolt, 200MA, I7, WAIT=1.0MS);

	LOGIC_CLOSE_PE_RELAY(IO_ALLPINS,WAIT=3MS);

	LOGIC_SET_DRV_LEVEL(IO_ALLPINS, _C_vccVolt, 0.0V, 0.0V, VR1);
	LOGIC_SET_CMP_LEVEL(IO_ALLPINS,_C_vccVolt*0.55,_C_vccVolt*0.45,VR1);
	LOGIC_SET_DRV_LEVEL(TP, _C_vccVolt, 0.0V, 0.0V, VR1);
	LOGIC_SET_CMP_LEVEL(TP,0.8,0.3,VR1);
	WAIT(10MS);

@@END_MACRO 

@@MACRO POWER_ON_SHMOO(double _C_vccVolt)

	LOGIC_FORCE_DPS(VCC, _C_vccVolt, 200MA, I7, WAIT=1.0MS);
	LOGIC_FORCE_DPS(VCCA, _C_vccVolt, 200MA, I7, WAIT=1.0MS);

	
	LOGIC_CLOSE_PE_RELAY(IO_ALLPINS,WAIT=3MS);
	LOGIC_SET_DRV_LEVEL(IO_ALLPINS, _C_vccVolt, 0.0V, 0.0V, VR1);
	LOGIC_SET_CMP_LEVEL(IO_ALLPINS,_C_vccVolt*0.55,_C_vccVolt*0.45,VR1);
	LOGIC_SET_DRV_LEVEL(TP, _C_vccVolt, 0.0V, 0.0V, VR1);
	LOGIC_SET_CMP_LEVEL(TP,0.8,0.3,VR1);
	WAIT(5MS);

@@END_MACRO 

@@MACRO POWER_OFF()
	LOGIC_SET_DRV_LEVEL(IO_ALLPINS, 0.0V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_CMP_LEVEL(IO_ALLPINS, 0.0V, 0.0V, VR1);

	LOGIC_DISCONNECT_PPMU_PIN(IO_ALLPINS);
	
	LOGIC_CLOSE_PE_RELAY(NULL,WAIT=3MS);
	
	LOGIC_FORCE_DPS(VCCA, 0.0V, 200MA, I7, WAIT=1.0MS);	
	LOGIC_FORCE_DPS(VCC, 0.0V, 200MA, I7, WAIT=1.0MS);

	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCC,OFF,WAIT=1.0MS);
	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCCA,OFF,WAIT=1.0MS);  

	LOGIC_CLOSE_PMU_RELAY(NULL,WAIT=0.5MS);
	WAIT(10mS);

@@END_MACRO 


@@MACRO POWER_VREFBUF_OFF()

	IO_CLOSE_USER_RELAY(NULL,WAIT=1MS);

	LOGIC_SET_DRV_LEVEL(IO_ALLPINS, 0.0V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_CMP_LEVEL(IO_ALLPINS, 0.0V, 0.0V, VR1);

	LOGIC_DISCONNECT_PPMU_PIN(IO_ALLPINS);

	LOGIC_CLOSE_PE_RELAY(NULL,WAIT=3MS);

	LOGIC_FORCE_DPS(VCCA, 0.0V, 200MA, I7, WAIT=1.0MS);	
	LOGIC_FORCE_DPS(VCC, 0.0V, 200MA, I7, WAIT=1.0MS);

	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCC,OFF,WAIT=1.0MS);
	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCCA,OFF,WAIT=1.0MS);  

	LOGIC_CLOSE_PMU_RELAY(NULL,WAIT=0.5MS);
	WAIT(10mS);

@@END_MACRO 
//////////////////////////////////////////////////////////////////
//
//           Sub Flow
//
//////////////////////////////////////////////////////////////////
void Polyfit(double x[],double y[],double n,double *c0, double *c1) 
{
    //Fit the data (x_i, y_i) to the linear relationship ----> Y = c0 + c1 x
	double m_x = 0, m_y = 0, m_dx2 = 0, m_dxdy = 0;

    for(int i=0;i<n;i++)
    {
		m_x += (x[i] - m_x) / (i + 1.0);
		m_y += (y[i] - m_y) / (i + 1.0);
	}
		
    for(int i=0;i<n;i++)
    {
		double dx = x[i] - m_x;
		double dy = y[i] - m_y;
		
		m_dx2 += (dx * dx - m_dx2) / (i + 1.0);
		m_dxdy += (dx * dy - m_dxdy) / (i + 1.0);
	
	}	
	double b = m_dxdy / m_dx2;
	double a = m_y - m_x * b;
	
	*c0 = a;
	*c1 = b;
	
} 


int checkPortBit(int count, ...) 
{
    va_list args;
    va_start(args, count);
	
	int all_bits_set = 1;
   
    for (int i = 0; i < count; i++) 
    {
        int param = va_arg(args, int);
        int port = (param >> 4) & 0x0F;
        
        if (port == 0) {
            va_end(args);
            return 1;
        }
        
        int bit = param & 0x0F;
        
        int port_max = 0;
        switch (port) 
        {
            case 1: port_max = PINA_MAX; break;
            case 2: port_max = PINB_MAX; break;
            case 3: port_max = PINC_MAX; break;
            case 4: port_max = PIND_MAX; break;
            case 5: port_max = PINE_MAX; break;
            case 6: port_max = PINF_MAX; break;
            default: 
                all_bits_set = 0;
                continue;
        }
        
        if ((port_max & (1U << bit)) == 0) 
        {
			all_bits_set = 0;
        }
    }
    
    va_end(args);
    return all_bits_set;
}

@@MACRO set_pdr_trim_data(int* a)

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a[T_SOCKET]; //data
	}

	LOGIC_WRITE_PATTERN_MEMORY(set_pdr_dac:a_data_st,set_pdr_dac:a_data_sp,PA13,GB1, BIT_COUNT=4, SERIAL,FAST_MODE,VERIFY_DATA);

	RUN_PATTERN(set_pdr_dac:START,set_pdr_dac:END,1,TS_5MHZ);

@@END_MACRO

@@MACRO set_vrefbuf1p024_trim_data(int* a)

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a[T_SOCKET]; //data
	}

	LOGIC_WRITE_PATTERN_MEMORY(set_vrefbuf1p024_dac:a_data_st,set_vrefbuf1p024_dac:a_data_sp,PA13,GB1, BIT_COUNT=8, SERIAL,FAST_MODE,VERIFY_DATA);

	RUN_PATTERN(set_vrefbuf1p024_dac:START,set_vrefbuf1p024_dac:END,1,TS_5MHZ);

@@END_MACRO

@@MACRO set_vrefbuf2p048_trim_data(int* a)

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a[T_SOCKET]; //data
	}

	LOGIC_WRITE_PATTERN_MEMORY(set_vrefbuf2p048_dac:a_data_st,set_vrefbuf2p048_dac:a_data_sp,PA13,GB1, BIT_COUNT=8, SERIAL,FAST_MODE,VERIFY_DATA);

	RUN_PATTERN(set_vrefbuf2p048_dac:START,set_vrefbuf2p048_dac:END,1,TS_5MHZ);

@@END_MACRO

@@MACRO set_vrefbuf2p5_trim_data(int* a)

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a[T_SOCKET]; //data
	}

	LOGIC_WRITE_PATTERN_MEMORY(set_vrefbuf2p5_dac:a_data_st,set_vrefbuf2p5_dac:a_data_sp,PA13,GB1, BIT_COUNT=8, SERIAL,FAST_MODE,VERIFY_DATA);

	RUN_PATTERN(set_vrefbuf2p5_dac:START,set_vrefbuf2p5_dac:END,1,TS_5MHZ);

@@END_MACRO

@@MACRO set_vrefbuf2p9_trim_data(int* a)

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a[T_SOCKET]; //data
	}

	LOGIC_WRITE_PATTERN_MEMORY(set_vrefbuf2p9_dac:a_data_st,set_vrefbuf2p9_dac:a_data_sp,PA13,GB1, BIT_COUNT=8, SERIAL,FAST_MODE,VERIFY_DATA);

	RUN_PATTERN(set_vrefbuf2p9_dac:START,set_vrefbuf2p9_dac:END,1,TS_5MHZ);

@@END_MACRO

@@MACRO set_vrefbuf4p096_trim_data(int* a)

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[0+T_SOCKET*64]=0;
		GB[0+T_SOCKET*64]=a[T_SOCKET]; //data
	}

	LOGIC_WRITE_PATTERN_MEMORY(set_vrefbuf4p096_dac:a_data_st,set_vrefbuf4p096_dac:a_data_sp,PA13,GB1, BIT_COUNT=8, SERIAL,FAST_MODE,VERIFY_DATA);

	RUN_PATTERN(set_vrefbuf4p096_dac:START,set_vrefbuf4p096_dac:END,1,TS_5MHZ);

@@END_MACRO

//////////////////////////////////////////////////////////////////
//
//           Main Flow
//
//////////////////////////////////////////////////////////////////

@@PLAN Os_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Os_Test; 

	CALL_MACRO test_start();
	
	IO_CLOSE_USER_RELAY(NULL,WAIT=1MS);
	WAIT(3MS);
	
	LOGIC_SET_DRV_LEVEL(IO_ALLPINS, 0.0V, 0.0V, 0.0V, VR1);
	LOGIC_SET_CMP_LEVEL(IO_ALLPINS,0.0V,0.0V,VR1);	
	
	LOGIC_CLOSE_PE_RELAY(IO_ALLPINS,WAIT=3MS);

	LOGIC_FORCE_DPS(VCC, 0.0V, 200MA, I7, WAIT=0.5MS);
	//LOGIC_FORCE_DPS(VCCA, 0.0V, 200MA, I7, WAIT=0.5MS);
	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCC,ON,WAIT=1MS);
	//LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCCA,ON,WAIT=1MS);
	WAIT(5MS);
	
	LOGIC_PPMU_FV(IO_ALLPINS,0.0V, E2, I5);
	///////////////////////OSTEST pins/////////////////////
	//LOGIC_PPMU_FV(EVEN_pins,0.0V, E2, I5);
	LOGIC_FAST_CONTINUITY_TEST(ODD_pins,-100uA,I4,UP_LIMIT=3.3v,DOWN_LIMIT=-3.3v,WAIT=100US);
	C_COMPARE(ODD_pins, DOWN_LIMIT=-1.2, UP_LIMIT=-0.2, UNIT=V, LOG_ALIAS=OS_[PINGROUP], LOG_UNIT=V);

	//LOGIC_PPMU_FV(ODD_pins,0.0V, E2, I5);
	
	LOGIC_FAST_CONTINUITY_TEST(EVEN_pins,-100uA,I4,UP_LIMIT=3.3v,DOWN_LIMIT=-3.3v,WAIT=100US); 
	C_COMPARE(EVEN_pins, DOWN_LIMIT=-1.2, UP_LIMIT=-0.2, UNIT=V, LOG_ALIAS=OS_[PINGROUP], LOG_UNIT=V); 

   ///////////////////////TP pin/////////////////////
	//LOGIC_PPMU_FV(TP,0.0V, E2, I5);
	LOGIC_FAST_CONTINUITY_TEST(TP,-100uA,I4,UP_LIMIT=3.3v,DOWN_LIMIT=-3.3v,WAIT=100US);
	C_COMPARE(TP, DOWN_LIMIT=-3.0, UP_LIMIT=-0.2, UNIT=V, LOG_ALIAS=OS_[PINGROUP], LOG_UNIT=V);

	LOGIC_DISCONNECT_PPMU_PIN(IO_ALLPINS);
			
	LOGIC_CLOSE_PE_RELAY(NULL,WAIT=3MS);
	//WAIT(3000MS);		
	LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCC,OFF,WAIT=1MS);
	//LOGIC_CLOSE_DPS_OUTPUT_RELAY(VCCA,OFF,WAIT=1MS);
	WAIT(5MS);
  
    
	CONDITION
		IF_FAIL 
		REJECT_BIN = 3;
@@END_PLAN

@@PLAN sealring_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = sealring_Test; 
	
	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_sealring_mode:START,enter_sealring_mode:END,1,TS_5MHZ); 
	
	///////////////////////////////////////////////////////////////////////////

	LOGIC_PPMU_FV(PD0, 5V,  E2, I5);
	LOGIC_PPMU_FV(PA0, 3V,  E1, I6);

	LOGIC_PPMU_MV(PD1, MEAS_LOOP=8, AVG);
	LOGIC_PPMU_MV(PA1, MEAS_LOOP=8, AVG);
	
	C_ASSIGN(GB3,PD1);
	C_ASSIGN(GB7,PD1);
	C_ASSIGN(GB4,PA1);
	C_SUB(GB3, GB4);

    LOGIC_PPMU_MI(PD0, MEAS_LOOP=8, AVG);
    LOGIC_PPMU_MI(PA0, MEAS_LOOP=8, AVG);
	
	C_ASSIGN(GB5,PD0);
	C_ASSIGN(GB6,PA0);
	C_SUB(GB5, GB6);
	C_DIV(GB5, 2);
	
	C_DIV(GB3, GB5);
	C_DIV(GB3, 1000);

	C_COMPARE(GB3,DOWN_LIMIT=0, UP_LIMIT=18, LOG_ALIAS= sealring_PD1_PA1);
	
	///////////////////////////////////////////////////////////////////////////

	LOGIC_PPMU_MV(PB8, MEAS_LOOP=8, AVG);
	C_ASSIGN(GB3,GB7);
	C_ASSIGN(GB4,PB8);
	C_SUB(GB3, GB4);
	
	C_DIV(GB3, GB5);
	C_DIV(GB3, 1000);

	C_COMPARE(GB3,DOWN_LIMIT=0, UP_LIMIT=18, LOG_ALIAS= sealring_PD1_PB8);
	
	///////////////////////////////////////////////////////////////////////////

	LOGIC_PPMU_MV(PC10, MEAS_LOOP=8, AVG);
	C_ASSIGN(GB3,GB7);
	C_ASSIGN(GB4,PC10);
	C_SUB(GB3, GB4);
	
	C_DIV(GB3, GB5);
	C_DIV(GB3, 1000);

	C_COMPARE(GB3,DOWN_LIMIT=0, UP_LIMIT=18, LOG_ALIAS= sealring_PD1_PC10);
	
	///////////////////////////////////////////////////////////////////////////

	LOGIC_PPMU_MV(PB2, MEAS_LOOP=8, AVG);
	C_ASSIGN(GB3,GB7);
	C_ASSIGN(GB4,PB2);
	C_SUB(GB3, GB4);
	
	C_DIV(GB3, GB5);
	C_DIV(GB3, 1000);

	C_COMPARE(GB3,DOWN_LIMIT=0, UP_LIMIT=18, LOG_ALIAS= sealring_PD1_PB2);

	CALL_MACRO POWER_OFF(); 
	
	
	CONDITION
		IF_FAIL 
		REJECT_BIN = 60;
@@END_PLAN

@@PLAN Hsi_Pre_Check
	SITE_SEQUENCE      = OFF;
	//GO_THROUGH         = ON;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Hsi_Pre_Check;
	
	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_option0:START,fbist_page_erase_option0:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_option0_PA14_CLK:START,fbist_page_prog_option0_PA14_CLK:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_option0_PA14_CLK:START,fbist_page_read_option0_PA14_CLK:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF(); 
	
	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(PT104_HSI_8_PA4_MCO:START,PT104_HSI_8_PA4_MCO:END,1,TS_5MHZ);

	LOGIC_SET_CMP_LEVEL(PA4, 2V, 2V, VR1);
	LOGIC_TMU_STARTPIN(PA4, VOH, POS);  // Should use VOH for STARTPIN
	LOGIC_TMU_STOPPIN(PA4, VOL, POS);  // Should use VOL for STARTPIN
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=128, HYS_OFF);

	LOGIC_TMU_MEAS_FREQ(UP_LIMIT=63.4375KHZ, DOWN_LIMIT=61.5625KHZ, TIME_OUT=50ms,LOG_ALIAS=HSI_check_8M,LOG_UNIT=Hz, BinNo=15);
	//LOGIC_TMU_MEAS_FREQ(TIME_OUT=50ms,LOG_ALIAS=HSI_pre_check_8M,LOG_UNIT=Hz, BinNo=15);

	/////////////////////////////////HSI_16M_D128//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_HSI_16_PA4_MCO:START,PT104_HSI_16_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_OFF);

	LOGIC_TMU_MEAS_FREQ(UP_LIMIT=126.875KHZ, DOWN_LIMIT=123.125KHZ, TIME_OUT=50ms,LOG_ALIAS=HSI_check_16M,LOG_UNIT=Hz, BinNo=15);
	//LOGIC_TMU_MEAS_FREQ(TIME_OUT=50ms,LOG_ALIAS=HSI_pre_check_16M,LOG_UNIT=Hz, BinNo=15);

	/////////////////////////////////HSI_24M_D128//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_HSI_24_PA4_MCO:START,PT104_HSI_24_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_OFF);
	WAIT(3MS);
	LOGIC_TMU_MEAS_FREQ(UP_LIMIT=190.3125KHZ, DOWN_LIMIT=184.6875KHZ, TIME_OUT=50ms,LOG_ALIAS=HSI_check_24M,LOG_UNIT=Hz, BinNo=15);
	//LOGIC_TMU_MEAS_FREQ(TIME_OUT=50ms,LOG_ALIAS=HSI_pre_check_24M,LOG_UNIT=Hz, BinNo=15);
	
	/////////////////////////////////HSI_48M_D128//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_HSI_48_PA4_MCO:START,PT104_HSI_48_PA4_MCO:END,1,TS_5MHZ);

	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_OFF);

	LOGIC_TMU_MEAS_FREQ(UP_LIMIT=380.625KHZ, DOWN_LIMIT=369.375KHZ, TIME_OUT=50ms,LOG_ALIAS=HSI_check_48M,LOG_UNIT=Hz, BinNo=15);
	//LOGIC_TMU_MEAS_FREQ(TIME_OUT=50ms,LOG_ALIAS=HSI_pre_check_48M,LOG_UNIT=Hz, BinNo=15);
	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
		REJECT_BIN =24;
@@END_PLAN



@@PLAN HSI_Trim_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = HSI_Trim_Test; 

	/////////////////////download////////////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(HSI_TRIM_V01_01:START,HSI_TRIM_V01_01:END,1,TS_5MHZ);

	CALL_MACRO POWER_OFF();


	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(PA123_01_1mS:START,PA123_01_1mS:END,1,TS_5MHZ);

	RUN_PATTERN(PA14_1KHZ:START,PA14_1KHZ:END,1,VIH_5MHZ);           
	WAIT(300MS); 
	LOGIC_CLEAR_CONT( );

	WAIT(5MS);
	RUN_PATTERN(PA11PA13_Cmp_HH:START,PA11PA13_Cmp_HH:END,1,TS_5MHZ);
			

	CALL_MACRO POWER_OFF();

	CALL_MACRO POWER_ON(_C_VCC_TYP);
	


	int  hsi_TrimData[MAX_SITE][32];
	int j,k;
	char log_msg[32];

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	LOGIC_SET_AC_DATALOG(fbist_capture_hsiTrim_bank1:START,fbist_capture_hsiTrim_bank1:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL);        
	RUN_PATTERN(fbist_capture_hsiTrim_bank1:START,fbist_capture_hsiTrim_bank1:END,1,TS_5MHZ);  
	LOGIC_READ_LOG(uid_read, PA13,256, 1,BIN,TRIG_PINNAME=TRIGPIN);                                                     

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{

		if (Sys_ActiveSite[T_SOCKET] == 0) continue;
		for(j=0;j<32;j++)//j=page_byte
		{
			hsi_TrimData[T_SOCKET][j]=0;
			for(k=0;k<8;k++)
			{
				hsi_TrimData[T_SOCKET][j] += ((int)Sys_SW_BUFFER_DATA[T_SOCKET][8*j+k]<<(7-k));
				//hsi_TrimData[T_SOCKET][j] += ((int)Sys_SW_BUFFER_DATA[T_SOCKET][8*j+k]<<(7-k));
			} 
		}
		
		HSI_8M_DAC_FINAL[T_SOCKET]=hsi_TrimData[T_SOCKET][2]*256+hsi_TrimData[T_SOCKET][3];
		HSI_16M_DAC_FINAL[T_SOCKET]=hsi_TrimData[T_SOCKET][6]*256+hsi_TrimData[T_SOCKET][7];
		HSI_24M_DAC_FINAL[T_SOCKET]=hsi_TrimData[T_SOCKET][10]*256+hsi_TrimData[T_SOCKET][11];
		HSI_48M_DAC_FINAL[T_SOCKET]=hsi_TrimData[T_SOCKET][22]*256+hsi_TrimData[T_SOCKET][23];

		sprintf(log_msg,"hs_8m_%04X",HSI_8M_DAC_FINAL[T_SOCKET]);
		WRITELN(log_msg);
		sprintf(log_msg,"hs_16m_%04X",HSI_16M_DAC_FINAL[T_SOCKET]);
		WRITELN(log_msg);
		sprintf(log_msg,"hs_24m_%04X",HSI_24M_DAC_FINAL[T_SOCKET]);
		WRITELN(log_msg);
		sprintf(log_msg,"hs_48m_%04X",HSI_48M_DAC_FINAL[T_SOCKET]);
		WRITELN(log_msg);              
	}   		
	

	CALL_MACRO POWER_OFF();	
	
	
	
	CONDITION
		IF_FAIL 
		REJECT_BIN = 5;
@@END_PLAN	


@@PLAN DAC_Trim_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = DAC_Trim_Test; 

	/////////////////////download////////////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(DAC_TRIM_V01_00:START,DAC_TRIM_V01_00:END,1,TS_5MHZ);

	CALL_MACRO POWER_OFF();

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(PA13_1010_5mS:START,PA13_1010_5mS:END,1,TS_5MHZ);

	WAIT(100MS);

	RUN_PATTERN(PA0PA1_Cmp_HH:START,PA0PA1_Cmp_HH:END,1,TS_5MHZ);

	LOGIC_PPMU_FI(PA7, 0uA, E1, I1);   

	LOGIC_PPMU_MV(PA7, DOWN_LIMIT=0.387V, UP_LIMIT=2.473V, MEAS_LOOP=8, AVG , LOG_ALIAS=DAC, LOG_UNIT=V);

	WAIT(10MS);

	//////////////////////////Capture DAC_TrimCode/////////////////////////////
	//RUN_PATTERN(PT104_DAC_SRAM_CAP:START,PT104_DAC_SRAM_CAP:END,1,TS_500K);

	int k;
	char log_msg[32];

	LOGIC_SET_AC_DATALOG(PT104_DAC_SRAM_CAP:START,PT104_DAC_SRAM_CAP:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL);        
	RUN_PATTERN(PT104_DAC_SRAM_CAP:START,PT104_DAC_SRAM_CAP:END,1,TS_500K);  
	LOGIC_READ_LOG(uid_read, PA13,8, 1,BIN,TRIG_PINNAME=TRIGPIN);                                                     

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0) continue;

		DAC_DAC_FINAL[T_SOCKET]=0;
		for(k=0;k<8;k++)
		{
			DAC_DAC_FINAL[T_SOCKET] += ((int)Sys_SW_BUFFER_DATA[T_SOCKET][k]<<(k));
			DAC_DAC_FINAL[T_SOCKET] = 32;
		} 

		sprintf(log_msg,"dac_%02X",DAC_DAC_FINAL[T_SOCKET]);
		WRITELN(log_msg);
            
	}     		

	RUN_PATTERN(NRST_01_5mS:START,NRST_01_5mS:END,1,TS_5MHZ);       	

	CALL_MACRO POWER_OFF();
	
	CONDITION
		IF_FAIL 
		REJECT_BIN = 5;
@@END_PLAN

@@PLAN Trimdata_Read
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Trimdata_Read; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	//******************trim0 capture***********************
	
	LOGIC_SET_AC_DATALOG(trim0_capture:START,trim0_capture:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL); 
	LOGIC_DAQ_TRANSFER_SETTING(PA13,"8,7,6,5,4,3,2,1",TRIG=PTN_TRIG);
	RUN_PATTERN(trim0_capture:START,trim0_capture:END,1,TS_5MHZ); 
	
	LOGIC_DAQ_DATA_READ(DATA_COUNT=56,FAST_MODE);
	
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
 		if(Sys_ActiveSite[T_SOCKET]==0)continue;

		REG_FLASH_OP0[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][6]*256+Sys_SW_BUFFER_DATA[T_SOCKET][7];
		REG_FLASH_OP1[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][2]*256+Sys_SW_BUFFER_DATA[T_SOCKET][3];
		REG_FLASH_OP2[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][14]*256+Sys_SW_BUFFER_DATA[T_SOCKET][15];
		REG_FLASH_OP3[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][10]*256+Sys_SW_BUFFER_DATA[T_SOCKET][11];
		REG_FLASH_OP4[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][22]*256+Sys_SW_BUFFER_DATA[T_SOCKET][23];
		REG_FLASH_OP5[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][18]*256+Sys_SW_BUFFER_DATA[T_SOCKET][19];
		REG_FLASH_OP6[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][30]*256+Sys_SW_BUFFER_DATA[T_SOCKET][31];
		REG_FLASH_OP7[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][26]*256+Sys_SW_BUFFER_DATA[T_SOCKET][27];
		REG_FLASH_OPVR0[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][38]*256+Sys_SW_BUFFER_DATA[T_SOCKET][39];
		REG_FLASH_OPVR1[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][34]*256+Sys_SW_BUFFER_DATA[T_SOCKET][35];
		REG_FLASH_OPVR2[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][46]*256+Sys_SW_BUFFER_DATA[T_SOCKET][47];
		REG_FLASH_OPVR3[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][42]*256+Sys_SW_BUFFER_DATA[T_SOCKET][43];
		REG_FLASH_OPVR4[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][54]*256+Sys_SW_BUFFER_DATA[T_SOCKET][55];
		REG_FLASH_OPVR5[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][50]*256+Sys_SW_BUFFER_DATA[T_SOCKET][51];
	}

	//******************trim1 capture***********************
	
	LOGIC_SET_AC_DATALOG(trim1_capture:START,trim1_capture:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL); 
	LOGIC_DAQ_TRANSFER_SETTING(PA13,"8,7,6,5,4,3,2,1",TRIG=PTN_TRIG);
	RUN_PATTERN(trim1_capture:START,trim1_capture:END,1,TS_5MHZ); 
	
	LOGIC_DAQ_DATA_READ(DATA_COUNT=60,FAST_MODE);


	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
 		if(Sys_ActiveSite[T_SOCKET]==0)continue;

		REG_PMU_TRIM0[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][6]*256+Sys_SW_BUFFER_DATA[T_SOCKET][7];
		REG_PMU_TRIM1[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][2]*256+Sys_SW_BUFFER_DATA[T_SOCKET][3];
		REG_PMU_TRIM2[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][14]*256+Sys_SW_BUFFER_DATA[T_SOCKET][15];
		REG_PMU_TRIM3[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][10]*256+Sys_SW_BUFFER_DATA[T_SOCKET][11];
		REG_CLK_TRIM0[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][22]*256+Sys_SW_BUFFER_DATA[T_SOCKET][23];
		REG_CLK_TRIM1[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][18]*256+Sys_SW_BUFFER_DATA[T_SOCKET][19];
		REG_CLK_TRIM2[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][26]*256+Sys_SW_BUFFER_DATA[T_SOCKET][27];
		REG_ANA_IP_TRIM0[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][34]*256+Sys_SW_BUFFER_DATA[T_SOCKET][35];
		REG_ANA_IP_TRIM1[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][30]*256+Sys_SW_BUFFER_DATA[T_SOCKET][31];
		
		REG_ANA_MUX_TRIM0[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][42]*256+Sys_SW_BUFFER_DATA[T_SOCKET][43];
		REG_ANA_MUX_TRIM1[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][38]*256+Sys_SW_BUFFER_DATA[T_SOCKET][39];
		REG_ANA_MUX_TRIM2[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][50]*256+Sys_SW_BUFFER_DATA[T_SOCKET][51];
		//REG_ANA_MUX_TRIM2[T_SOCKET]=0X000F;
		REG_ANA_MUX_TRIM3[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][46]*256+Sys_SW_BUFFER_DATA[T_SOCKET][47];
		REG_ANA_MUX_TRIM4[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][58]*256+Sys_SW_BUFFER_DATA[T_SOCKET][59];
		REG_ANA_MUX_TRIM5[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][54]*256+Sys_SW_BUFFER_DATA[T_SOCKET][55];
	}
	
	//******************factory23 capture***********************
	LOGIC_SET_AC_DATALOG(factory23_capture:START,factory23_capture:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL); 
	LOGIC_DAQ_TRANSFER_SETTING(PA13,"8,7,6,5,4,3,2,1",TRIG=PTN_TRIG);
	RUN_PATTERN(factory23_capture:START,factory23_capture:END,1,TS_5MHZ); 
	
	LOGIC_DAQ_DATA_READ(DATA_COUNT=32,FAST_MODE);

	
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
 		if(Sys_ActiveSite[T_SOCKET]==0) continue;

		REG_REDRA_CFG0[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][6]*256+Sys_SW_BUFFER_DATA[T_SOCKET][7];
		REG_REDRA_CFG1[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][2]*256+Sys_SW_BUFFER_DATA[T_SOCKET][3];
		REG_REDRA_CFG2[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][14]*256+Sys_SW_BUFFER_DATA[T_SOCKET][15];
		REG_REDRA_CFG3[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][10]*256+Sys_SW_BUFFER_DATA[T_SOCKET][11];
		REG_REDRA_CFG4[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][22]*256+Sys_SW_BUFFER_DATA[T_SOCKET][23];
		REG_REDRA_CFG5[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][18]*256+Sys_SW_BUFFER_DATA[T_SOCKET][19];
		REG_REDRA_CFG6[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][30]*256+Sys_SW_BUFFER_DATA[T_SOCKET][31];
		REG_REDRA_CFG7[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][26]*256+Sys_SW_BUFFER_DATA[T_SOCKET][27];			
	
	}


	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if(Sys_ActiveSite[T_SOCKET]==0)continue;
		
		//You need to check it by yourself
		VREF0P8_ABS_DAC_FINAL[T_SOCKET]=(REG_PMU_TRIM0[T_SOCKET]&0x01E0)>>5;
		IREF1U_DAC_FINAL[T_SOCKET]=(REG_PMU_TRIM1[T_SOCKET]&0x000F)>>0;
		ISA_DAC_FINAL[T_SOCKET]=(REG_FLASH_OP3[T_SOCKET]&0x00F8)>>3;
		VPOSE_DAC_FINAL[T_SOCKET]=(REG_FLASH_OP6[T_SOCKET]&0x03E0)>>5;
		VNEGE_DAC_FINAL[T_SOCKET]=(REG_FLASH_OP6[T_SOCKET]&0x001F)>>0;
		VPOSP_DAC_FINAL[T_SOCKET]=(REG_FLASH_OP0[T_SOCKET]&0x03E0)>>5;
		VPOSP_DAC_FINAL[T_SOCKET]=(REG_FLASH_OP5[T_SOCKET]&0x03E0)>>5;
		VNEGP_DAC_FINAL[T_SOCKET]=(REG_FLASH_OP0[T_SOCKET]&0x001F)>>0;
		VNEGP_DAC_FINAL[T_SOCKET]=(REG_FLASH_OP5[T_SOCKET]&0x001F)>>0;
		IHVPL_DAC_FINAL[T_SOCKET]=(REG_FLASH_OP1[T_SOCKET]&0x01F0)>>4;
		VBL_DAC_FINAL[T_SOCKET]=(REG_FLASH_OP0[T_SOCKET]&0x7C00)>>10;
		ADC1_IREF_DAC_FINAL[T_SOCKET]=(REG_ANA_IP_TRIM0[T_SOCKET]&0x000F)>>0;
		ADC2_IREF_DAC_FINAL[T_SOCKET]=(REG_ANA_IP_TRIM0[T_SOCKET]&0x0F00)>>8;
	}

	//set all trimming final data to Fbist  vposp
    //////////////////////VREF0P8////////////////////////
    write_pat_temp_arry(VREF0P8_ABS_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:vref0p8_st, set_all_final_vposp:vref0p8_sp, PA13, GB1, BIT_COUNT=4, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////IREF1U////////////////////////
    write_pat_temp_arry(IREF1U_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:iref1u_st, set_all_final_vposp:iref1u_sp, PA13, GB1, BIT_COUNT=3, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////ISA////////////////////////
    write_pat_temp_arry(ISA_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:isa_st, set_all_final_vposp:isa_sp, PA13, GB1, BIT_COUNT=5, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////user VPOSE////////////////////////
    write_pat_temp_arry(VPOSE_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:ers_pdac_st, set_all_final_vposp:ers_pdac_sp, PA13, GB1, BIT_COUNT=5, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////user VNEGE////////////////////////
    write_pat_temp_arry(VNEGE_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:ers_ndac_st, set_all_final_vposp:ers_ndac_sp, PA13, GB1, BIT_COUNT=5, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////VPOSP////////////////////////
    write_pat_temp_arry(VPOSP_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:pre_pdac_st, set_all_final_vposp:pre_pdac_sp, PA13, GB1, BIT_COUNT=5, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////user VPOSP////////////////////////
    write_pat_temp_arry(VPOSP_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:prog_pdac_st, set_all_final_vposp:prog_pdac_sp, PA13, GB1, BIT_COUNT=5, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////VNEGP////////////////////////
    write_pat_temp_arry(VNEGP_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:pre_ndac_st, set_all_final_vposp:pre_ndac_sp, PA13, GB1, BIT_COUNT=5, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////user VNEGP////////////////////////
    write_pat_temp_arry(VNEGP_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:prog_ndac_st, set_all_final_vposp:prog_ndac_sp, PA13, GB1, BIT_COUNT=5, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////IHVPL////////////////////////
    //write_pat_temp_arry(IHVPL_DAC_FINAL); // data
    //LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:ihvpl_st, set_all_final_vposp:ihvpl_sp, PA13, GB1, BIT_COUNT=5, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////VBL////////////////////////
    write_pat_temp_arry(VBL_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:vbl_st, set_all_final_vposp:vbl_sp, PA13, GB1, BIT_COUNT=4, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////ADC1////////////////////////
    //write_pat_temp_arry(ADC1_IREF_DAC_FINAL); // data
    //LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:adc1_st, set_all_final_vposp:adc1_sp, PA13, GB1, BIT_COUNT=4, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////ADC2////////////////////////
    //write_pat_temp_arry(ADC2_IREF_DAC_FINAL); // data
    //LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:adc2_st, set_all_final_vposp:adc2_sp, PA13, GB1, BIT_COUNT=4, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////VCSL////////////////////////
    write_pat_temp_arry(VCSL_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:vcsl_st, set_all_final_vposp:vcsl_sp, PA13, GB1, BIT_COUNT=3, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////VNEG2////////////////////////
    write_pat_temp_arry(VNEG2_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:vneg2_st, set_all_final_vposp:vneg2_sp, PA13, GB1, BIT_COUNT=3, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

    //////////////////////VBL////////////////////////
    write_pat_temp_arry(VBL_DAC_FINAL); // data

    LOGIC_WRITE_PATTERN_MEMORY(set_all_final_vposp:vbl_st, set_all_final_vposp:vbl_sp, PA13, GB1, BIT_COUNT=4, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

  //******************trim0 pattern**************************

    //******************FLASH_OP0**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OP0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op0_w_p_st, fbist_page_prog_trim0:flash_op0_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op0_r_p_st, fbist_page_read_trim0:flash_op0_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OP0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op0_w_n_st, fbist_page_prog_trim0:flash_op0_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op0_r_n_st, fbist_page_read_trim0:flash_op0_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OP1**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OP1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op1_w_p_st, fbist_page_prog_trim0:flash_op1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op1_r_p_st, fbist_page_read_trim0:flash_op1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OP1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op1_w_n_st, fbist_page_prog_trim0:flash_op1_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op1_r_n_st, fbist_page_read_trim0:flash_op1_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OP2**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OP2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op2_w_p_st, fbist_page_prog_trim0:flash_op2_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op2_r_p_st, fbist_page_read_trim0:flash_op2_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OP2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op2_w_n_st, fbist_page_prog_trim0:flash_op2_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op2_r_n_st, fbist_page_read_trim0:flash_op2_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OP3**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OP3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op3_w_p_st, fbist_page_prog_trim0:flash_op3_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op3_r_p_st, fbist_page_read_trim0:flash_op3_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OP3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op3_w_n_st, fbist_page_prog_trim0:flash_op3_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op3_r_n_st, fbist_page_read_trim0:flash_op3_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OP4**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OP4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op4_w_p_st, fbist_page_prog_trim0:flash_op4_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op4_r_p_st, fbist_page_read_trim0:flash_op4_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OP4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op4_w_n_st, fbist_page_prog_trim0:flash_op4_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op4_r_n_st, fbist_page_read_trim0:flash_op4_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OP5**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OP5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op5_w_p_st, fbist_page_prog_trim0:flash_op5_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op5_r_p_st, fbist_page_read_trim0:flash_op5_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OP5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op5_w_n_st, fbist_page_prog_trim0:flash_op5_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op5_r_n_st, fbist_page_read_trim0:flash_op5_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OP6**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OP6); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op6_w_p_st, fbist_page_prog_trim0:flash_op6_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op6_r_p_st, fbist_page_read_trim0:flash_op6_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OP6); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op6_w_n_st, fbist_page_prog_trim0:flash_op6_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op6_r_n_st, fbist_page_read_trim0:flash_op6_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OP7**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OP7); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op7_w_p_st, fbist_page_prog_trim0:flash_op7_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op7_r_p_st, fbist_page_read_trim0:flash_op7_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OP7); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_op7_w_n_st, fbist_page_prog_trim0:flash_op7_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_op7_r_n_st, fbist_page_read_trim0:flash_op7_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OPVR0**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OPVR0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr0_w_p_st, fbist_page_prog_trim0:flash_opvr0_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr0_r_p_st, fbist_page_read_trim0:flash_opvr0_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OPVR0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr0_w_n_st, fbist_page_prog_trim0:flash_opvr0_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr0_r_n_st, fbist_page_read_trim0:flash_opvr0_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OPVR1**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OPVR1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr1_w_p_st, fbist_page_prog_trim0:flash_opvr1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr1_r_p_st, fbist_page_read_trim0:flash_opvr1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OPVR1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr1_w_n_st, fbist_page_prog_trim0:flash_opvr1_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr1_r_n_st, fbist_page_read_trim0:flash_opvr1_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OPVR2**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OPVR2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr2_w_p_st, fbist_page_prog_trim0:flash_opvr2_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr2_r_p_st, fbist_page_read_trim0:flash_opvr2_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OPVR2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr2_w_n_st, fbist_page_prog_trim0:flash_opvr2_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr2_r_n_st, fbist_page_read_trim0:flash_opvr2_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OPVR3**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OPVR3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr3_w_p_st, fbist_page_prog_trim0:flash_opvr3_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr3_r_p_st, fbist_page_read_trim0:flash_opvr3_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OPVR3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr3_w_n_st, fbist_page_prog_trim0:flash_opvr3_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr3_r_n_st, fbist_page_read_trim0:flash_opvr3_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OPVR4**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OPVR4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr4_w_p_st, fbist_page_prog_trim0:flash_opvr4_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr4_r_p_st, fbist_page_read_trim0:flash_opvr4_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OPVR4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr4_w_n_st, fbist_page_prog_trim0:flash_opvr4_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr4_r_n_st, fbist_page_read_trim0:flash_opvr4_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************FLASH_OPVR5**************************
    CALL_MACRO write_pat_temp_arry(REG_FLASH_OPVR5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr5_w_p_st, fbist_page_prog_trim0:flash_opvr5_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr5_r_p_st, fbist_page_read_trim0:flash_opvr5_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_FLASH_OPVR5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim0:flash_opvr5_w_n_st, fbist_page_prog_trim0:flash_opvr5_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim0:flash_opvr5_r_n_st, fbist_page_read_trim0:flash_opvr5_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

  //******************trim1 pattern**************************

    //******************PMU_TRIM0**************************
    CALL_MACRO write_pat_temp_arry(REG_PMU_TRIM0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim0_w_p_st, fbist_page_prog_trim1:pmu_trim0_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim0_r_p_st, fbist_page_read_trim1:pmu_trim0_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_PMU_TRIM0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim0_w_n_st, fbist_page_prog_trim1:pmu_trim0_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim0_r_n_st, fbist_page_read_trim1:pmu_trim0_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************PMU_TRIM1**************************
    CALL_MACRO write_pat_temp_arry(REG_PMU_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim1_w_p_st, fbist_page_prog_trim1:pmu_trim1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim1_r_p_st, fbist_page_read_trim1:pmu_trim1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_PMU_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim1_w_n_st, fbist_page_prog_trim1:pmu_trim1_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim1_r_n_st, fbist_page_read_trim1:pmu_trim1_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************PMU_TRIM2**************************
    CALL_MACRO write_pat_temp_arry(REG_PMU_TRIM2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim2_w_p_st, fbist_page_prog_trim1:pmu_trim2_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim2_r_p_st, fbist_page_read_trim1:pmu_trim2_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_PMU_TRIM2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim2_w_n_st, fbist_page_prog_trim1:pmu_trim2_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim2_r_n_st, fbist_page_read_trim1:pmu_trim2_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************PMU_TRIM3**************************
    CALL_MACRO write_pat_temp_arry(REG_PMU_TRIM3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim3_w_p_st, fbist_page_prog_trim1:pmu_trim3_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim3_r_p_st, fbist_page_read_trim1:pmu_trim3_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_PMU_TRIM3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim3_w_n_st, fbist_page_prog_trim1:pmu_trim3_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim3_r_n_st, fbist_page_read_trim1:pmu_trim3_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************CLK_TRIM0**************************
    CALL_MACRO write_pat_temp_arry(REG_CLK_TRIM0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:clk_trim0_w_p_st, fbist_page_prog_trim1:clk_trim0_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:clk_trim0_r_p_st, fbist_page_read_trim1:clk_trim0_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_CLK_TRIM0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:clk_trim0_w_n_st, fbist_page_prog_trim1:clk_trim0_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:clk_trim0_r_n_st, fbist_page_read_trim1:clk_trim0_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************CLK_TRIM1**************************
    CALL_MACRO write_pat_temp_arry(REG_CLK_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:clk_trim1_w_p_st, fbist_page_prog_trim1:clk_trim1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:clk_trim1_r_p_st, fbist_page_read_trim1:clk_trim1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_CLK_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:clk_trim1_w_n_st, fbist_page_prog_trim1:clk_trim1_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:clk_trim1_r_n_st, fbist_page_read_trim1:clk_trim1_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************CLK_TRIM2**************************
    CALL_MACRO write_pat_temp_arry(REG_CLK_TRIM2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:clk_trim2_w_p_st, fbist_page_prog_trim1:clk_trim2_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:clk_trim2_r_p_st, fbist_page_read_trim1:clk_trim2_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_CLK_TRIM2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:clk_trim2_w_n_st, fbist_page_prog_trim1:clk_trim2_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:clk_trim2_r_n_st, fbist_page_read_trim1:clk_trim2_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_IP_TRIM0**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_IP_TRIM0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_ip_trim0_w_p_st, fbist_page_prog_trim1:ana_ip_trim0_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_ip_trim0_r_p_st, fbist_page_read_trim1:ana_ip_trim0_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_IP_TRIM0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_ip_trim0_w_n_st, fbist_page_prog_trim1:ana_ip_trim0_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_ip_trim0_r_n_st, fbist_page_read_trim1:ana_ip_trim0_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_IP_TRIM1**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_IP_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_ip_trim1_w_p_st, fbist_page_prog_trim1:ana_ip_trim1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_ip_trim1_r_p_st, fbist_page_read_trim1:ana_ip_trim1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_IP_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_ip_trim1_w_n_st, fbist_page_prog_trim1:ana_ip_trim1_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_ip_trim1_r_n_st, fbist_page_read_trim1:ana_ip_trim1_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_MUX_TRIM0**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_MUX_TRIM0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim0_w_p_st, fbist_page_prog_trim1:ana_mux_trim0_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim0_r_p_st, fbist_page_read_trim1:ana_mux_trim0_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_MUX_TRIM0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim0_w_n_st, fbist_page_prog_trim1:ana_mux_trim0_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim0_r_n_st, fbist_page_read_trim1:ana_mux_trim0_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_MUX_TRIM1**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_MUX_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim1_w_p_st, fbist_page_prog_trim1:ana_mux_trim1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim1_r_p_st, fbist_page_read_trim1:ana_mux_trim1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_MUX_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim1_w_n_st, fbist_page_prog_trim1:ana_mux_trim1_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim1_r_n_st, fbist_page_read_trim1:ana_mux_trim1_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_MUX_TRIM2**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_MUX_TRIM2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim2_w_p_st, fbist_page_prog_trim1:ana_mux_trim2_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim2_r_p_st, fbist_page_read_trim1:ana_mux_trim2_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_MUX_TRIM2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim2_w_n_st, fbist_page_prog_trim1:ana_mux_trim2_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim2_r_n_st, fbist_page_read_trim1:ana_mux_trim2_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_MUX_TRIM3**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_MUX_TRIM3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim3_w_p_st, fbist_page_prog_trim1:ana_mux_trim3_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim3_r_p_st, fbist_page_read_trim1:ana_mux_trim3_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_MUX_TRIM3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim3_w_n_st, fbist_page_prog_trim1:ana_mux_trim3_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim3_r_n_st, fbist_page_read_trim1:ana_mux_trim3_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_MUX_TRIM4**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_MUX_TRIM4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim4_w_p_st, fbist_page_prog_trim1:ana_mux_trim4_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim4_r_p_st, fbist_page_read_trim1:ana_mux_trim4_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_MUX_TRIM4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim4_w_n_st, fbist_page_prog_trim1:ana_mux_trim4_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim4_r_n_st, fbist_page_read_trim1:ana_mux_trim4_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_MUX_TRIM5**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_MUX_TRIM5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim5_w_p_st, fbist_page_prog_trim1:ana_mux_trim5_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim5_r_p_st, fbist_page_read_trim1:ana_mux_trim5_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_MUX_TRIM5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim5_w_n_st, fbist_page_prog_trim1:ana_mux_trim5_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim5_r_n_st, fbist_page_read_trim1:ana_mux_trim5_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);
  
  	//******************factory23 pattern**************************

    //******************REDRA_CFG0**************************
    CALL_MACRO write_pat_temp_arry(REG_REDRA_CFG0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg0_w_p_st, fbist_page_prog_factory23:redra_cfg0_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg0_r_p_st, fbist_page_read_factory23:redra_cfg0_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	
    CALL_MACRO Bitwise_not_arry(REG_REDRA_CFG0); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg0_w_n_st, fbist_page_prog_factory23:redra_cfg0_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg0_r_n_st, fbist_page_read_factory23:redra_cfg0_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);

    //******************REDRA_CFG1**************************
    CALL_MACRO write_pat_temp_arry(REG_REDRA_CFG1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg1_w_p_st, fbist_page_prog_factory23:redra_cfg1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg1_r_p_st, fbist_page_read_factory23:redra_cfg1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	
    CALL_MACRO Bitwise_not_arry(REG_REDRA_CFG1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg1_w_n_st, fbist_page_prog_factory23:redra_cfg1_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg1_r_n_st, fbist_page_read_factory23:redra_cfg1_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);

    //******************REDRA_CFG2**************************
    CALL_MACRO write_pat_temp_arry(REG_REDRA_CFG2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg2_w_p_st, fbist_page_prog_factory23:redra_cfg2_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg2_r_p_st, fbist_page_read_factory23:redra_cfg2_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	
    CALL_MACRO Bitwise_not_arry(REG_REDRA_CFG2); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg2_w_n_st, fbist_page_prog_factory23:redra_cfg2_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg2_r_n_st, fbist_page_read_factory23:redra_cfg2_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);

    //******************REDRA_CFG3**************************
    CALL_MACRO write_pat_temp_arry(REG_REDRA_CFG3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg3_w_p_st, fbist_page_prog_factory23:redra_cfg3_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg3_r_p_st, fbist_page_read_factory23:redra_cfg3_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	
    CALL_MACRO Bitwise_not_arry(REG_REDRA_CFG3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg3_w_n_st, fbist_page_prog_factory23:redra_cfg3_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg3_r_n_st, fbist_page_read_factory23:redra_cfg3_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);

    //******************REDRA_CFG4**************************
    CALL_MACRO write_pat_temp_arry(REG_REDRA_CFG4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg4_w_p_st, fbist_page_prog_factory23:redra_cfg4_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg4_r_p_st, fbist_page_read_factory23:redra_cfg4_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	
    CALL_MACRO Bitwise_not_arry(REG_REDRA_CFG4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg4_w_n_st, fbist_page_prog_factory23:redra_cfg4_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg4_r_n_st, fbist_page_read_factory23:redra_cfg4_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);

    //******************REDRA_CFG5**************************
    CALL_MACRO write_pat_temp_arry(REG_REDRA_CFG5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg5_w_p_st, fbist_page_prog_factory23:redra_cfg5_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg5_r_p_st, fbist_page_read_factory23:redra_cfg5_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	
    CALL_MACRO Bitwise_not_arry(REG_REDRA_CFG5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg5_w_n_st, fbist_page_prog_factory23:redra_cfg5_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg5_r_n_st, fbist_page_read_factory23:redra_cfg5_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);

    //******************REDRA_CFG6**************************
    CALL_MACRO write_pat_temp_arry(REG_REDRA_CFG6); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg6_w_p_st, fbist_page_prog_factory23:redra_cfg6_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg6_r_p_st, fbist_page_read_factory23:redra_cfg6_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);

    CALL_MACRO Bitwise_not_arry(REG_REDRA_CFG6); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg6_w_n_st, fbist_page_prog_factory23:redra_cfg6_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg6_r_n_st, fbist_page_read_factory23:redra_cfg6_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);

    //******************REDRA_CFG7**************************
    CALL_MACRO write_pat_temp_arry(REG_REDRA_CFG7); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg7_w_p_st, fbist_page_prog_factory23:redra_cfg7_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg7_r_p_st, fbist_page_read_factory23:redra_cfg7_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	
    CALL_MACRO Bitwise_not_arry(REG_REDRA_CFG7); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_factory23:redra_cfg7_w_n_st, fbist_page_prog_factory23:redra_cfg7_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_factory23:redra_cfg7_r_n_st, fbist_page_read_factory23:redra_cfg7_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);

  
	CALL_MACRO POWER_OFF();
	
  ////////////////////////check///////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	//RUN_PATTERN(fbist_page_read_FT:START,fbist_page_read_FT:END,1,TS_5MHZ);  

	//RUN_PATTERN(fbist_page_read_option0:START,fbist_page_read_option0:END,1,TS_5MHZ);  

	RUN_PATTERN(fbist_page_read_option1:START,fbist_page_read_option1:END,1,TS_5MHZ);  

	RUN_PATTERN(fbist_page_read_trim0:START,fbist_page_read_trim0:END,1,TS_5MHZ);  

	RUN_PATTERN(fbist_page_read_trim1:START,fbist_page_read_trim1:END,1,TS_5MHZ);  

	//RUN_PATTERN(fbist_page_read_factory23:START,fbist_page_read_factory23:END,1,TS_5MHZ);  

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 7;
@@END_PLAN


@@PLAN Pdr_Trim
	SITE_SEQUENCE      = OFF;
	GO_THROUGH				 = ON;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Pdr_Trim; 
	
  int trimDac[MAX_SITE],pdrPassflag[MAX_SITE];

  int dacArray[16]={8,9,10,11,12,13,14,15,0,1,2,3,4,5,6,7};

  int cyc=0;
  int endCyc=4;
  char cycMsg[48];

  //initial
  for(I=0;I<MAX_SITE;I++)
  {
    trimDac[I]=8;
    pdrPassflag[I]=0;
  }
  
  CALL_MACRO POWER_ON(_C_VCC_TYP);
  
	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 
	
	CALL_MACRO set_pdr_trim_data(trimDac);
	
	CALL_MACRO POWER_ON_SHMOO(_C_VCC_PDR_TAR);
	
	for(cyc=0;cyc<16;cyc++)
	{
		sprintf(cycMsg,"pdr_trim_index_%d",cyc);
    
		for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
		{ 
			trimDac[T_SOCKET]=dacArray[cyc];
		} 
		
		CALL_MACRO POWER_ON_SHMOO(_C_VCC_TYP);

		set_pdr_trim_data(trimDac);
		
		CALL_MACRO POWER_ON_SHMOO(_C_VCC_PDR_TAR);

		RUN_PATTERN(read_status_mode:START,read_status_mode:END,1,TS_5MHZ);
    
		for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                                                                                               
		{     
			if (Sys_ActiveSite[T_SOCKET] == 0)continue;
			if(Sys_DriverResult[T_SOCKET]==0)
			{
				PDR_DAC_FINAL[T_SOCKET]=trimDac[T_SOCKET];
				GB[4+T_SOCKET*64]=trimDac[T_SOCKET];
			}
			else
			{
				if(trimDac[T_SOCKET]==8)
				{
					PDR_DAC_FINAL[T_SOCKET]=8;
					pdrPassflag[T_SOCKET]=1;
				}
			}
			SYS_SetTestResult(PASS,T_SOCKET);
		}
	}
	C_COMPARE(GB5,DOWN_LIMIT=0, UP_LIMIT=15, LOG_ALIAS= Pdr_DAC_Final);
	
	CALL_MACRO POWER_OFF();
	CALL_MACRO POWER_ON(_C_VCC_TYP);
  
	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 
	
	set_pdr_trim_data(PDR_DAC_FINAL);
	
	CALL_MACRO POWER_ON_SHMOO(_C_VCC_PDR_MIN);
	
	RUN_PATTERN(read_status_mode:START,read_status_mode:END,1,TS_5MHZ);
	
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                                                                                               
	{     
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		if(Sys_DriverResult[T_SOCKET]>0.5)SYS_SetTestResult(PASS,T_SOCKET);
		else SYS_SetTestResult(FAIL,T_SOCKET);
	} 
	
	CALL_MACRO POWER_OFF();
	
	CONDITION
		IF_FAIL 
		REJECT_BIN = 7;
@@END_PLAN


@@PLAN Vrefbuf1P024_Trim
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf1P024_Trim; 

	double trimTar=1.024;

	double trimFinalValue[MAX_SITE];
	int trimDac[MAX_SITE];
	int cyc=0;

   int dacArray[127]={0};
   for(int index=0;index<127;index++)
   {
   	 //skip max DAC
   	 if(index<64) dacArray[index]=index+64;
   	 else dacArray[index]=index-64; 
   }

    int dacIndex[MAX_SITE];
	int firstIndex=sizeof(dacArray)/sizeof(dacArray[0])/2;
	//int binAryCyc=(int)(log((double)(sizeof(dacArray)/sizeof(dacArray[0])+1))/log(2.0))-2;
	int binAryCyc=5;

    //initial
    for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{ 
		GB[1+T_SOCKET*64]=dacArray[firstIndex]; // trimDac = GB2
		trimDac[T_SOCKET]=dacArray[firstIndex];
		dacIndex[T_SOCKET]=firstIndex;
		GB[2+T_SOCKET*64]=0; // trimValue = GB3
		GB[3+T_SOCKET*64]=0; // trimFinalDac = GB4
		trimFinalValue[T_SOCKET]=0.0;
	} 

	//CALL_MACRO POWER_ON(_C_VCC_TYP);
	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf1p024_mode:START,enter_vrefbuf1p024_mode:END,1,TS_5MHZ); 

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ);  
 

    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
	do
	{
		CALL_MACRO set_vrefbuf1p024_trim_data(trimDac);
		
		RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
		WAIT(1mS); 

        LOGIC_PPMU_MV(PA0, DOWN_LIMIT=0.507V, UP_LIMIT=1.541V, MEAS_LOOP=8, AVG , LOG_ALIAS=VREFBUF1P024_LOG_MSG, LOG_UNIT=V);
			
		RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);


		C_ASSIGN(GB3,PA0);
		for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
		{
			if(Sys_ActiveSite[T_SOCKET]==0)continue;
			if(fabs(GB[2+T_SOCKET*64]-trimTar)<fabs(trimFinalValue[T_SOCKET]-trimTar))
			{
				trimFinalValue[T_SOCKET] = GB[2+T_SOCKET*64];
				VREFBUF1P024_DAC_FINAL[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			if (GB[2+T_SOCKET*64]<trimTar)
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] + (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			else
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] - (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

		}

		binAryCyc-=1;

	}while(binAryCyc>=-1);

	CALL_MACRO set_vrefbuf1p024_trim_data(VREFBUF1P024_DAC_FINAL);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[4+T_SOCKET*64]=VREFBUF1P024_DAC_FINAL[T_SOCKET];
	}

	C_COMPARE(GB5,DOWN_LIMIT=0, UP_LIMIT=255, LOG_ALIAS= Vrefbuf1p024_dac_f);
	
	RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(2mS);
    LOGIC_PPMU_MV(PA0, DOWN_LIMIT=1.019V, UP_LIMIT=1.029V, MEAS_LOOP=8, AVG , LOG_ALIAS=Vrefbuf1p024_value_f, LOG_UNIT=V);

	RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);


	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ);

    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 45;
@@END_PLAN


@@PLAN Vrefbuf2P048_Trim
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf2P048_Trim; 

	double trimTar=2.048;

	double trimFinalValue[MAX_SITE];
	int trimDac[MAX_SITE];
	int cyc=0;
	
	int dacArray[127]={0};
	for(int index=0;index<127;index++)
	{
	 //skip max DAC
	 if(index<64) dacArray[index]=index+64;
	 else dacArray[index]=index-64; 
	}

	int dacIndex[MAX_SITE];
	int firstIndex=sizeof(dacArray)/sizeof(dacArray[0])/2;
	//int binAryCyc=(int)(log((double)(sizeof(dacArray)/sizeof(dacArray[0])+1))/log(2.0))-2;
	int binAryCyc=5;

	//initial
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{ 
		GB[1+T_SOCKET*64]=dacArray[firstIndex]; // trimDac = GB2
		trimDac[T_SOCKET]=dacArray[firstIndex];
		dacIndex[T_SOCKET]=firstIndex;
		GB[2+T_SOCKET*64]=0; // trimValue = GB3
		GB[3+T_SOCKET*64]=0; // trimFinalDac = GB4
		trimFinalValue[T_SOCKET]=0.0;
	} 

	//CALL_MACRO POWER_ON(_C_VCC_TYP);
	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf2p048_mode:START,enter_vrefbuf2p048_mode:END,1,TS_5MHZ); 

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ);  

	LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
	do
	{
		CALL_MACRO set_vrefbuf2p048_trim_data(trimDac);

		RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
		WAIT(1mS); 

		LOGIC_PPMU_MV(PA0, DOWN_LIMIT=1.014V, UP_LIMIT=3.082V, MEAS_LOOP=8, AVG , LOG_ALIAS=VREFBUF2P048_LOG_MSG, LOG_UNIT=V);
			
		RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);


		C_ASSIGN(GB3,PA0);
		for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
		{
			if(Sys_ActiveSite[T_SOCKET]==0)continue;
			if(fabs(GB[2+T_SOCKET*64]-trimTar)<fabs(trimFinalValue[T_SOCKET]-trimTar))
			{
				trimFinalValue[T_SOCKET] = GB[2+T_SOCKET*64];
				VREFBUF2P048_DAC_FINAL[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			if (GB[2+T_SOCKET*64]<trimTar)
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] + (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			else
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] - (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

		}

		binAryCyc-=1;

	}while(binAryCyc>=-1);

	CALL_MACRO set_vrefbuf2p048_trim_data(VREFBUF2P048_DAC_FINAL);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[4+T_SOCKET*64]=VREFBUF2P048_DAC_FINAL[T_SOCKET];
	}

	C_COMPARE(GB5,DOWN_LIMIT=0, UP_LIMIT=255, LOG_ALIAS= Vrefbuf2p048_dac_f);
	
	RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(2mS);
	LOGIC_PPMU_MV(PA0, DOWN_LIMIT=2.038V, UP_LIMIT=2.058V, MEAS_LOOP=8, AVG , LOG_ALIAS=Vrefbuf2p048_value_f, LOG_UNIT=V);

	RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);


	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ);

	LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 45;
@@END_PLAN


@@PLAN Vrefbuf2P5_Trim
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf2P5_Trim; 

	double trimTar=2.5;

	double trimFinalValue[MAX_SITE];
	int trimDac[MAX_SITE];
	int cyc=0;

	int dacArray[127]={0};
	for(int index=0;index<127;index++)
	{
	 //skip max DAC
	 if(index<64) dacArray[index]=index+64;
	 else dacArray[index]=index-64; 
	}

	int dacIndex[MAX_SITE];
	int firstIndex=sizeof(dacArray)/sizeof(dacArray[0])/2;
	//int binAryCyc=(int)(log((double)(sizeof(dacArray)/sizeof(dacArray[0])+1))/log(2.0))-2;
	int binAryCyc=5;

	//initial
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{ 
		GB[1+T_SOCKET*64]=dacArray[firstIndex]; // trimDac = GB2
		trimDac[T_SOCKET]=dacArray[firstIndex];
		dacIndex[T_SOCKET]=firstIndex;
		GB[2+T_SOCKET*64]=0; // trimValue = GB3
		GB[3+T_SOCKET*64]=0; // trimFinalDac = GB4
		trimFinalValue[T_SOCKET]=0.0;
	} 

	//CALL_MACRO POWER_ON(_C_VCC_TYP);
	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf2p5_mode:START,enter_vrefbuf2p5_mode:END,1,TS_5MHZ); 

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ);  

	LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
	do
	{
		CALL_MACRO set_vrefbuf2p5_trim_data(trimDac);
		
		RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
		WAIT(1mS); 

		LOGIC_PPMU_MV(PA0, DOWN_LIMIT=1.238V, UP_LIMIT=3.763V, MEAS_LOOP=8, AVG , LOG_ALIAS=VREFBUF2P5_LOG_MSG, LOG_UNIT=V);
			
		RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);


		C_ASSIGN(GB3,PA0);
		for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
		{
			if(Sys_ActiveSite[T_SOCKET]==0)continue;
			if(fabs(GB[2+T_SOCKET*64]-trimTar)<fabs(trimFinalValue[T_SOCKET]-trimTar))
			{
				trimFinalValue[T_SOCKET] = GB[2+T_SOCKET*64];
				VREFBUF2P5_DAC_FINAL[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			if (GB[2+T_SOCKET*64]<trimTar)
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] + (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			else
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] - (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

		}

		binAryCyc-=1;

	}while(binAryCyc>=-1);

	CALL_MACRO set_vrefbuf2p5_trim_data(VREFBUF2P5_DAC_FINAL);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[4+T_SOCKET*64]=VREFBUF2P5_DAC_FINAL[T_SOCKET];
	}

	C_COMPARE(GB5,DOWN_LIMIT=0, UP_LIMIT=255, LOG_ALIAS= Vrefbuf2p5_dac_f);
	
	RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(2mS);
	LOGIC_PPMU_MV(PA0, DOWN_LIMIT=2.487V, UP_LIMIT=2.513V, MEAS_LOOP=8, AVG , LOG_ALIAS=Vrefbuf2p5_value_f, LOG_UNIT=V);

	RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);


	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ);

	LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 45;
@@END_PLAN

@@PLAN Vrefbuf2P9_Trim
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf2P9_Trim; 

	double trimTar=2.9;

	double trimFinalValue[MAX_SITE];
	int trimDac[MAX_SITE];
	int cyc=0;
	
	int dacArray[127]={0};
	for(int index=0;index<127;index++)
	{
	 //skip max DAC
	 if(index<64) dacArray[index]=index+64;
	 else dacArray[index]=index-64; 
	}

	int dacIndex[MAX_SITE];
	int firstIndex=sizeof(dacArray)/sizeof(dacArray[0])/2;
	//int binAryCyc=(int)(log((double)(sizeof(dacArray)/sizeof(dacArray[0])+1))/log(2.0))-2;
	int binAryCyc=5;

	//initial
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{ 
		GB[1+T_SOCKET*64]=dacArray[firstIndex]; // trimDac = GB2
		trimDac[T_SOCKET]=dacArray[firstIndex];
		dacIndex[T_SOCKET]=firstIndex;
		GB[2+T_SOCKET*64]=0; // trimValue = GB3
		GB[3+T_SOCKET*64]=0; // trimFinalDac = GB4
		trimFinalValue[T_SOCKET]=0.0;
	} 

	//CALL_MACRO POWER_ON(_C_VCC_TYP);
	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf2p9_mode:START,enter_vrefbuf2p9_mode:END,1,TS_5MHZ); 

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ);  

	LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
	do
	{
		CALL_MACRO set_vrefbuf2p9_trim_data(trimDac);
		
		RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
		WAIT(1mS); 

		LOGIC_PPMU_MV(PA0, DOWN_LIMIT=1.435V, UP_LIMIT=4.364V, MEAS_LOOP=8, AVG , LOG_ALIAS=VREFBUF2P9_LOG_MSG, LOG_UNIT=V);
			
		RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);
		
		C_ASSIGN(GB3,PA0);
		for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
		{
			if(Sys_ActiveSite[T_SOCKET]==0)continue;
			if(fabs(GB[2+T_SOCKET*64]-trimTar)<fabs(trimFinalValue[T_SOCKET]-trimTar))
			{
				trimFinalValue[T_SOCKET] = GB[2+T_SOCKET*64];
				VREFBUF2P9_DAC_FINAL[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			if (GB[2+T_SOCKET*64]<trimTar)
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] + (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			else
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] - (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

		}

		binAryCyc-=1;

	}while(binAryCyc>=-1);

	CALL_MACRO set_vrefbuf2p9_trim_data(VREFBUF2P9_DAC_FINAL);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[4+T_SOCKET*64]=VREFBUF2P9_DAC_FINAL[T_SOCKET];
	}

	C_COMPARE(GB5,DOWN_LIMIT=0, UP_LIMIT=255, LOG_ALIAS= Vrefbuf2p9_dac_f);
	
	RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(2mS);
	LOGIC_PPMU_MV(PA0, DOWN_LIMIT=2.885V, UP_LIMIT=2.914V, MEAS_LOOP=8, AVG , LOG_ALIAS=Vrefbuf2p9_value_f, LOG_UNIT=V);

	RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);


	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ);

	LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 45;
@@END_PLAN


@@PLAN Vrefbuf4P096_Trim
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf4P096_Trim; 

	double trimTar=4.096;

	double trimFinalValue[MAX_SITE];
	int trimDac[MAX_SITE];
	int cyc=0;

	int dacArray[127]={0};
	for(int index=0;index<127;index++)
	{
	 //skip max DAC
	 if(index<64) dacArray[index]=index+64;
	 else dacArray[index]=index-64; 
	}

	int dacIndex[MAX_SITE];
	int firstIndex=sizeof(dacArray)/sizeof(dacArray[0])/2;
	//int binAryCyc=(int)(log((double)(sizeof(dacArray)/sizeof(dacArray[0])+1))/log(2.0))-2;
	int binAryCyc=5;

	//initial
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{ 
		GB[1+T_SOCKET*64]=dacArray[firstIndex]; // trimDac = GB2
		trimDac[T_SOCKET]=dacArray[firstIndex];
		dacIndex[T_SOCKET]=firstIndex;
		GB[2+T_SOCKET*64]=0; // trimValue = GB3
		GB[3+T_SOCKET*64]=0; // trimFinalDac = GB4
		trimFinalValue[T_SOCKET]=0.0;
	} 

	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_MAX);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf4p096_mode:START,enter_vrefbuf4p096_mode:END,1,TS_5MHZ); 

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ);  

	LOGIC_PPMU_FI(PA0, 0uA, E2, I1);

	do
	{

		CALL_MACRO set_vrefbuf4p096_trim_data(trimDac);

		RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
		WAIT(1mS);
		  

		LOGIC_PPMU_MV(PA0, DOWN_LIMIT=2.028V, UP_LIMIT=6.164V, MEAS_LOOP=8, AVG , LOG_ALIAS=VREFBUF4P096_LOG_MSG, LOG_UNIT=V);
			
		RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);

		C_ASSIGN(GB3,PA0);
		for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
		{
			if(Sys_ActiveSite[T_SOCKET]==0)continue;
			if(fabs(GB[2+T_SOCKET*64]-trimTar)<fabs(trimFinalValue[T_SOCKET]-trimTar))
			{
				trimFinalValue[T_SOCKET] = GB[2+T_SOCKET*64];
				VREFBUF4P096_DAC_FINAL[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			if (GB[2+T_SOCKET*64]<trimTar)
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] + (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

			else
			{
				dacIndex[T_SOCKET] = dacIndex[T_SOCKET] - (int)pow((float)2, (float)binAryCyc);
				trimDac[T_SOCKET] = dacArray[dacIndex[T_SOCKET]];
			}

		}

		binAryCyc-=1;

	}while(binAryCyc>=-1);

	CALL_MACRO set_vrefbuf4p096_trim_data(VREFBUF4P096_DAC_FINAL);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		GB[4+T_SOCKET*64]=VREFBUF4P096_DAC_FINAL[T_SOCKET];
	}

	C_COMPARE(GB5,DOWN_LIMIT=0, UP_LIMIT=255, LOG_ALIAS= Vrefbuf4p096_dac_f);

	RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(2mS);
	LOGIC_PPMU_MV(PA0, DOWN_LIMIT=4.076V, UP_LIMIT=4.116V, MEAS_LOOP=8, AVG , LOG_ALIAS=Vrefbuf4p096_value_f, LOG_UNIT=V);

	RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ);
			
	LOGIC_PPMU_FI(PA0, 0uA, E1, I1);

	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 45;
@@END_PLAN	


@@PLAN Read_UID
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Read_UID; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	//******************uid capture***********************

	LOGIC_SET_AC_DATALOG(uid_capture:START,uid_capture:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL); 
	LOGIC_DAQ_TRANSFER_SETTING(PA13,"8,7,6,5,4,3,2,1",TRIG=PTN_TRIG);
	RUN_PATTERN(uid_capture:START,uid_capture:END,1,TS_5MHZ); 
	
	LOGIC_DAQ_DATA_READ(DATA_COUNT=80,FAST_MODE);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		S_DATA[T_SOCKET]=0;
 		if(Sys_ActiveSite[T_SOCKET]==0)continue;
		REG_UID_0[T_SOCKET]=((int)Sys_SW_BUFFER_DATA[T_SOCKET][4]<<24)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][5]<<16)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][6]<<8)+(int)Sys_SW_BUFFER_DATA[T_SOCKET][7];
		REG_UID_1[T_SOCKET]=((int)Sys_SW_BUFFER_DATA[T_SOCKET][0]<<24)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][1]<<16)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][2]<<8)+(int)Sys_SW_BUFFER_DATA[T_SOCKET][3];
		REG_UID_2[T_SOCKET]=((int)Sys_SW_BUFFER_DATA[T_SOCKET][12]<<24)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][13]<<16)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][14]<<8)+(int)Sys_SW_BUFFER_DATA[T_SOCKET][15];
		REG_UID_3[T_SOCKET]=((int)Sys_SW_BUFFER_DATA[T_SOCKET][8]<<24)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][9]<<16)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][10]<<8)+(int)Sys_SW_BUFFER_DATA[T_SOCKET][11];
		REG_CPID[T_SOCKET]=((int)Sys_SW_BUFFER_DATA[T_SOCKET][16]<<24)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][17]<<16)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][18]<<8)+(int)Sys_SW_BUFFER_DATA[T_SOCKET][19];
		REG_CPVER[T_SOCKET]=((int)Sys_SW_BUFFER_DATA[T_SOCKET][20]<<24)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][21]<<16)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][22]<<8)+(int)Sys_SW_BUFFER_DATA[T_SOCKET][23];
		REG_CP3ID[T_SOCKET]=((int)Sys_SW_BUFFER_DATA[T_SOCKET][24]<<24)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][25]<<16)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][26]<<8)+(int)Sys_SW_BUFFER_DATA[T_SOCKET][27];
		///////////////////////////////temp lot id/////////////////////////////
		//REG_UID_0[T_SOCKET]=0x46533030;
		//REG_UID_1[T_SOCKET]=0x30383601;

	   //You need to check it by yourself
		VREFINT_W[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][28]*256+Sys_SW_BUFFER_DATA[T_SOCKET][29];
		VREFBUF1P024_W[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][32]*256+Sys_SW_BUFFER_DATA[T_SOCKET][33];
		VREFBUF2P048_W[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][40]*256+Sys_SW_BUFFER_DATA[T_SOCKET][41];
		VREFBUF2P5_W[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][36]*256+Sys_SW_BUFFER_DATA[T_SOCKET][37];
		VREFBUF2P9_W[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][48]*256+Sys_SW_BUFFER_DATA[T_SOCKET][49];
		REG_PROJECT[T_SOCKET]=((int)Sys_SW_BUFFER_DATA[T_SOCKET][44]<<24)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][45]<<16)+((int)Sys_SW_BUFFER_DATA[T_SOCKET][46]<<8)+(int)Sys_SW_BUFFER_DATA[T_SOCKET][47];
		VREFBUF4P096_W[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][52]*256+Sys_SW_BUFFER_DATA[T_SOCKET][53];
		REG_HSI_8M_TRIM[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][62]*256+Sys_SW_BUFFER_DATA[T_SOCKET][63];
		REG_HSI_16M_TRIM[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][58]*256+Sys_SW_BUFFER_DATA[T_SOCKET][59];
		REG_HSI_24M_TRIM[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][66]*256+Sys_SW_BUFFER_DATA[T_SOCKET][67];
		REG_HSI_48M_TRIM[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][70]*256+Sys_SW_BUFFER_DATA[T_SOCKET][71];
		TS_30C_W[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][78]*256+Sys_SW_BUFFER_DATA[T_SOCKET][79];
		TS_125C_W[T_SOCKET]=Sys_SW_BUFFER_DATA[T_SOCKET][74]*256+Sys_SW_BUFFER_DATA[T_SOCKET][75];
		
		char log_msg[32];

   }

	CALL_MACRO uid_div4(REG_UID_0,S_DATA,D_DATA,4);
	C_COMPARE(GB2, DOWN_LIMIT=48, UP_LIMIT=90,LOG_ALIAS=LOT1);   //48-90  //0X30-0X5A
	C_COMPARE(GB3, DOWN_LIMIT=48, UP_LIMIT=90,LOG_ALIAS=LOT2);
	C_COMPARE(GB4, DOWN_LIMIT=48, UP_LIMIT=90,LOG_ALIAS=LOT3);
	C_COMPARE(GB5, DOWN_LIMIT=48, UP_LIMIT=90,LOG_ALIAS=LOT4);
	CALL_MACRO uid_div4(REG_UID_1,S_DATA,D_DATA,4);
	C_COMPARE(GB2, DOWN_LIMIT=48, UP_LIMIT=90,LOG_ALIAS=LOT5);
	C_COMPARE(GB3, DOWN_LIMIT=48, UP_LIMIT=90,LOG_ALIAS=LOT6);
	C_COMPARE(GB4, DOWN_LIMIT=0, UP_LIMIT=256,LOG_ALIAS=LOT7);
	C_COMPARE(GB5, DOWN_LIMIT=1, UP_LIMIT=25,LOG_ALIAS=SLOT1);
	CALL_MACRO uid_div4(REG_UID_2,S_DATA,D_DATA,3); 
	C_COMPARE(GB2, DOWN_LIMIT=0, UP_LIMIT=256,LOG_ALIAS=X_Y1);
	C_COMPARE(GB3, DOWN_LIMIT=0, UP_LIMIT=256,LOG_ALIAS=X_Y2);
	C_COMPARE(GB4, DOWN_LIMIT=0, UP_LIMIT=256,LOG_ALIAS=X_Y3);

	C_COMPARE(GB18, DOWN_LIMIT=1, UP_LIMIT=764,LOG_ALIAS=X_Y);
	C_COMPARE(GB17, DOWN_LIMIT=0.5, UP_LIMIT=4096,LOG_ALIAS=DOUBLE);  

	
	//******************uid pattern**************************
	//******************REG_UID_0**************************
	CALL_MACRO write_pat_temp_long(REG_UID_0); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:reg_uid0_w_st, fbist_page_prog_uid:reg_uid0_w_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:reg_uid0_r_st, fbist_page_read_uid:reg_uid0_r_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	//******************REG_UID_1**************************
	CALL_MACRO write_pat_temp_long(REG_UID_1); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:reg_uid1_w_st, fbist_page_prog_uid:reg_uid1_w_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:reg_uid1_r_st, fbist_page_read_uid:reg_uid1_r_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	//******************REG_UID_2**************************
	CALL_MACRO write_pat_temp_long(REG_UID_2); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:reg_uid2_w_st, fbist_page_prog_uid:reg_uid2_w_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:reg_uid2_r_st, fbist_page_read_uid:reg_uid2_r_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	//******************REG_UID_3**************************
	CALL_MACRO write_pat_temp_long(REG_UID_3); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:reg_uid3_w_st, fbist_page_prog_uid:reg_uid3_w_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:reg_uid3_r_st, fbist_page_read_uid:reg_uid3_r_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	//******************REG_CPID**************************
	CALL_MACRO write_pat_temp_long(REG_CPID); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:reg_cpid_w_st, fbist_page_prog_uid:reg_cpid_w_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:reg_cpid_r_st, fbist_page_read_uid:reg_cpid_r_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	//******************REG_CPVER**************************
	CALL_MACRO write_pat_temp_long(REG_CPVER); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:reg_cpver_w_st, fbist_page_prog_uid:reg_cpver_w_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:reg_cpver_r_st, fbist_page_read_uid:reg_cpver_r_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	//******************REG_CP3ID**************************
	CALL_MACRO write_pat_temp_long(REG_CP3ID); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:reg_cp3id_w_st, fbist_page_prog_uid:reg_cp3id_w_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:reg_cp3id_r_st, fbist_page_read_uid:reg_cp3id_r_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
	//******************REG_PROJECT**************************
	CALL_MACRO write_pat_temp_long(REG_PROJECT); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:reg_project_w_st, fbist_page_prog_uid:reg_project_w_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:reg_project_r_st, fbist_page_read_uid:reg_project_r_sp, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE);
    
	//******************hsi**************************
    CALL_MACRO write_pat_temp_arry(REG_HSI_8M_TRIM); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_8m_trimw_p_st, fbist_page_prog_uid:hsi_8m_trimw_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_8m_trimr_p_st, fbist_page_read_uid:hsi_8m_trimr_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //CALL_MACRO Bitwise_not_arry(REG_HSI_8M_TRIM[T_SOCKET]); // data
    //LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_8m_trimw_n_st, fbist_page_prog_uid:hsi_8m_trimw_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    //LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_8m_trimr_n_st, fbist_page_read_uid:hsi_8m_trimr_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************hsi**************************
    CALL_MACRO write_pat_temp_arry(REG_HSI_16M_TRIM); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_16m_trimw_p_st, fbist_page_prog_uid:hsi_16m_trimw_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_16m_trimr_p_st, fbist_page_read_uid:hsi_16m_trimr_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //CALL_MACRO Bitwise_not_arry(REG_HSI_16M_TRIM); // data
    //LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_16m_trimw_n_st, fbist_page_prog_uid:hsi_16m_trimw_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    //LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_16m_trimr_n_st, fbist_page_read_uid:hsi_16m_trimr_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************hsi**************************
    CALL_MACRO write_pat_temp_arry(REG_HSI_24M_TRIM); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_24m_trimw_p_st, fbist_page_prog_uid:hsi_24m_trimw_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_24m_trimr_p_st, fbist_page_read_uid:hsi_24m_trimr_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //CALL_MACRO Bitwise_not_arry(REG_HSI_24M_TRIM); // data
    //LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_24m_trimw_n_st, fbist_page_prog_uid:hsi_24m_trimw_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    //LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_24m_trimr_n_st, fbist_page_read_uid:hsi_24m_trimr_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************hsi**************************
    CALL_MACRO write_pat_temp_arry(REG_HSI_48M_TRIM); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_48m_trimw_p_st, fbist_page_prog_uid:hsi_48m_trimw_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_48m_trimr_p_st, fbist_page_read_uid:hsi_48m_trimr_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //CALL_MACRO Bitwise_not_arry(REG_HSI_48M_TRIM); // data
    //LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_48m_trimw_n_st, fbist_page_prog_uid:hsi_48m_trimw_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    //LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_48m_trimr_n_st, fbist_page_read_uid:hsi_48m_trimr_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefint**************************
    CALL_MACRO write_pat_temp_arry(VREFINT_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefint_w_p_st, fbist_page_prog_uid:vrefint_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefint_r_p_st, fbist_page_read_uid:vrefint_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFINT_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefint_w_n_st, fbist_page_prog_uid:vrefint_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefint_r_n_st, fbist_page_read_uid:vrefint_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ts**************************
    CALL_MACRO write_pat_temp_arry(TS_30C_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:ts_30c_w_p_st, fbist_page_prog_uid:ts_30c_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:ts_30c_r_p_st, fbist_page_read_uid:ts_30c_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(TS_30C_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:ts_30c_w_n_st, fbist_page_prog_uid:ts_30c_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:ts_30c_r_n_st, fbist_page_read_uid:ts_30c_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefbuf1p024**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF1P024_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf1p024_w_p_st, fbist_page_prog_uid:vrefbuf1p024_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf1p024_r_p_st, fbist_page_read_uid:vrefbuf1p024_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF1P024_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf1p024_w_n_st, fbist_page_prog_uid:vrefbuf1p024_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf1p024_r_n_st, fbist_page_read_uid:vrefbuf1p024_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefbuf2p048**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF2P048_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p048_w_p_st, fbist_page_prog_uid:vrefbuf2p048_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p048_r_p_st, fbist_page_read_uid:vrefbuf2p048_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF2P048_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p048_w_n_st, fbist_page_prog_uid:vrefbuf2p048_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p048_r_n_st, fbist_page_read_uid:vrefbuf2p048_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefbuf2p5**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF2P5_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p5_w_p_st, fbist_page_prog_uid:vrefbuf2p5_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p5_r_p_st, fbist_page_read_uid:vrefbuf2p5_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF2P5_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p5_w_n_st, fbist_page_prog_uid:vrefbuf2p5_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p5_r_n_st, fbist_page_read_uid:vrefbuf2p5_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefbuf2p9**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF2P9_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p9_w_p_st, fbist_page_prog_uid:vrefbuf2p9_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p9_r_p_st, fbist_page_read_uid:vrefbuf2p9_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF2P9_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p9_w_n_st, fbist_page_prog_uid:vrefbuf2p9_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p9_r_n_st, fbist_page_read_uid:vrefbuf2p9_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefbuf4p096**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF4P096_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf4p096_w_p_st, fbist_page_prog_uid:vrefbuf4p096_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf4p096_r_p_st, fbist_page_read_uid:vrefbuf4p096_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF4P096_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf4p096_w_n_st, fbist_page_prog_uid:vrefbuf4p096_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf4p096_r_n_st, fbist_page_read_uid:vrefbuf4p096_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ts30**************************
    CALL_MACRO write_pat_temp_arry(TS_30C_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:ts_30c_w_p_st, fbist_page_prog_uid:ts_30c_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:ts_30c_r_p_st, fbist_page_read_uid:ts_30c_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(TS_30C_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:ts_30c_w_n_st, fbist_page_prog_uid:ts_30c_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:ts_30c_r_n_st, fbist_page_read_uid:ts_30c_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ts125**************************
    CALL_MACRO write_pat_temp_arry(TS_125C_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:ts_125c_w_p_st, fbist_page_prog_uid:ts_125c_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:ts_125c_r_p_st, fbist_page_read_uid:ts_125c_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(TS_125C_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:ts_125c_w_n_st, fbist_page_prog_uid:ts_125c_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:ts_125c_r_n_st, fbist_page_read_uid:ts_125c_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);


	/////////////////////////read//////////////////////////
	//RUN_PATTERN(fbist_page_read_uid:START,fbist_page_read_uid:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF(); 
		
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
 		if(Sys_ActiveSite[T_SOCKET]==0)continue;
 		
		REG_HSI_8M_TRIM[T_SOCKET]=(HSI_8M_DAC_FINAL[T_SOCKET]<<0);	
		REG_HSI_16M_TRIM[T_SOCKET]=(HSI_16M_DAC_FINAL[T_SOCKET]<<0);		
		REG_HSI_24M_TRIM[T_SOCKET]=(HSI_24M_DAC_FINAL[T_SOCKET]<<0);	
		REG_HSI_48M_TRIM[T_SOCKET]=(HSI_48M_DAC_FINAL[T_SOCKET]<<0);	

	} 		
 	
    //******************hsi**************************
    CALL_MACRO write_pat_temp_arry(REG_HSI_8M_TRIM); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_8m_trimw_p_st, fbist_page_prog_uid:hsi_8m_trimw_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_8m_trimr_p_st, fbist_page_read_uid:hsi_8m_trimr_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************hsi**************************
    CALL_MACRO write_pat_temp_arry(REG_HSI_16M_TRIM); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_16m_trimw_p_st, fbist_page_prog_uid:hsi_16m_trimw_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_16m_trimr_p_st, fbist_page_read_uid:hsi_16m_trimr_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************hsi**************************
    CALL_MACRO write_pat_temp_arry(REG_HSI_24M_TRIM); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_24m_trimw_p_st, fbist_page_prog_uid:hsi_24m_trimw_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_24m_trimr_p_st, fbist_page_read_uid:hsi_24m_trimr_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************hsi**************************
    CALL_MACRO write_pat_temp_arry(REG_HSI_48M_TRIM); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:hsi_48m_trimw_p_st, fbist_page_prog_uid:hsi_48m_trimw_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:hsi_48m_trimr_p_st, fbist_page_read_uid:hsi_48m_trimr_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);
	//special_mark
	if(strcmp(Sys_PJ_NAME,"L_PY32F420AC2CT7_25C_V00_50_8SS100_FT.PJ")==0)
	{
		CALL_MACRO write_pat_temp_fixed(0x40024009); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:KEY_ST, fbist_page_prog_uid:KEY_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0x000000DE); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:DE_ST, fbist_page_prog_uid:DE_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFFFFFF); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PA_ST, fbist_page_prog_uid:PA_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFFFF87); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PB_ST, fbist_page_prog_uid:PB_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFFFC00); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PC_ST, fbist_page_prog_uid:PC_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFF0FCF); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PD_ST, fbist_page_prog_uid:PD_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		
		PINA_MAX = 0xFFFF;
		PINB_MAX = 0xFF87;
		PINC_MAX = 0xFC00;
		PIND_MAX = 0x0FCF;
		PINE_MAX = 0x0000;
		PINF_MAX = 0x0000;
	}
	else if(strcmp(Sys_PJ_NAME,"Y_PY32F420AR1BTH_25C_V00_50_8SS100_FT.PJ")==0)
	{
		CALL_MACRO write_pat_temp_fixed(0x40024009); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:KEY_ST, fbist_page_prog_uid:KEY_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0x000000DE); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:DE_ST, fbist_page_prog_uid:DE_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFFEBFF); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PA_ST, fbist_page_prog_uid:PA_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFF0787); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PB_ST, fbist_page_prog_uid:PB_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFFFE3F); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PC_ST, fbist_page_prog_uid:PC_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFF0F3F); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PD_ST, fbist_page_prog_uid:PD_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		
		PINA_MAX = 0xFFFF;
		PINB_MAX = 0xFFFF;
		PINC_MAX = 0xFFFF;
		PIND_MAX = 0x07BB;//07FF
		PINE_MAX = 0x0000;
		PINF_MAX = 0x0000;
	}
	if(strcmp(Sys_PJ_NAME,"L_PY32F420AC1CT7_25C_V00_50_8SS100_FT.PJ")==0)
	{
		CALL_MACRO write_pat_temp_fixed(0x40024009); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:KEY_ST, fbist_page_prog_uid:KEY_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0x000000DE); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:DE_ST, fbist_page_prog_uid:DE_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFFEBFF); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PA_ST, fbist_page_prog_uid:PA_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFF0787); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PB_ST, fbist_page_prog_uid:PB_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFFFE3F); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PC_ST, fbist_page_prog_uid:PC_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		CALL_MACRO write_pat_temp_fixed(0xFFFF073F); // data
		LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PD_ST, fbist_page_prog_uid:PD_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
		
		PINA_MAX = 0xEBFF;
		PINB_MAX = 0x0787;
		PINC_MAX = 0xFE3F;
		PIND_MAX = 0x073F;
		PINE_MAX = 0x0000;
		PINF_MAX = 0x0000;
	}
 			
	CALL_MACRO POWER_ON(_C_VCC_TYP);

	////////////////////////erase///////////////////////////
	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);	

	//RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_uid:START,fbist_page_erase_uid:END,1,TS_5MHZ); 

	////////////////////////program/////////////////////////
	RUN_PATTERN(fbist_page_prog_uid:START,fbist_page_prog_uid:END,1,TS_5MHZ); 

	/////////////////////////read//////////////////////////
	//RUN_PATTERN(fbist_page_read_uid:START,fbist_page_read_uid:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF(); 

	CONDITION
		IF_FAIL 
		REJECT_BIN = 6;
@@END_PLAN


@@PLAN Trimdata_Write
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Trimdata_Write; 

	////////////////////////complete///////////////////////////
	
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
 		if(Sys_ActiveSite[T_SOCKET]==0)continue;
                        //{HSI_TC_TRIMCR_VDDK[3:0],HSI_ABS_TRIMCR_VDDK[11:0]}
                        //Default = 0x7DFF8200
		REG_CLK_TRIM0[T_SOCKET]=(HSI_8M_DAC_FINAL[T_SOCKET]<<0);
		REG_ANA_IP_TRIM1[T_SOCKET]=(REG_ANA_IP_TRIM1[T_SOCKET]&0xFFC0) + (DAC_DAC_FINAL[T_SOCKET]&0x3F);
		
                        //{VREFFBUF2P048_TRIM[7:0],VREFBUF1P024V_TRIM[7:0]})
                        //Default = 0xFFFF0000
		REG_ANA_MUX_TRIM3[T_SOCKET]=(VREFBUF2P048_DAC_FINAL[T_SOCKET]<<8)+(VREFBUF1P024_DAC_FINAL[T_SOCKET]<<0);

                        //{VREFFBUF2P9_TRIM[7:0],VREFFBUF2P5_TRIM[7:0]}
                        //Default = 0xFFFF0000
		REG_ANA_MUX_TRIM4[T_SOCKET]=(VREFBUF2P9_DAC_FINAL[T_SOCKET]<<8)+(VREFBUF2P5_DAC_FINAL[T_SOCKET]<<0);

                        //{8'h0,VREFFBUF4P096_TRIM[7:0]}
                        //Default = 0xFFFF0000
		REG_ANA_MUX_TRIM5[T_SOCKET]=(0<<8)+(VREFBUF4P096_DAC_FINAL[T_SOCKET]<<0);
		
		REG_PMU_TRIM1[T_SOCKET] = (REG_PMU_TRIM1[T_SOCKET]&0xFF0F)|(PDR_DAC_FINAL[T_SOCKET]<<4);
	}
    //******************PMU_TRIM1**************************
    CALL_MACRO write_pat_temp_arry(REG_PMU_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim1_w_p_st, fbist_page_prog_trim1:pmu_trim1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim1_r_p_st, fbist_page_read_trim1:pmu_trim1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_PMU_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:pmu_trim1_w_n_st, fbist_page_prog_trim1:pmu_trim1_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:pmu_trim1_r_n_st, fbist_page_read_trim1:pmu_trim1_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

	
    //******************ANA_IP_TRIM1**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_IP_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_ip_trim1_w_p_st, fbist_page_prog_trim1:ana_ip_trim1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_ip_trim1_r_p_st, fbist_page_read_trim1:ana_ip_trim1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_IP_TRIM1); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_ip_trim1_w_n_st, fbist_page_prog_trim1:ana_ip_trim1_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_ip_trim1_r_n_st, fbist_page_read_trim1:ana_ip_trim1_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

	
	//******************CLK_TRIM0**************************
	CALL_MACRO write_pat_temp_arry(REG_CLK_TRIM0); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:clk_trim0_w_p_st, fbist_page_prog_trim1:clk_trim0_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:clk_trim0_r_p_st, fbist_page_read_trim1:clk_trim0_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

	CALL_MACRO Bitwise_not_arry(REG_CLK_TRIM0); // data
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:clk_trim0_w_n_st, fbist_page_prog_trim1:clk_trim0_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
	LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:clk_trim0_r_n_st, fbist_page_read_trim1:clk_trim0_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);
	
    //******************ANA_MUX_TRIM3**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_MUX_TRIM3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim3_w_p_st, fbist_page_prog_trim1:ana_mux_trim3_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim3_r_p_st, fbist_page_read_trim1:ana_mux_trim3_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_MUX_TRIM3); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim3_w_n_st, fbist_page_prog_trim1:ana_mux_trim3_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim3_r_n_st, fbist_page_read_trim1:ana_mux_trim3_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_MUX_TRIM4**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_MUX_TRIM4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim4_w_p_st, fbist_page_prog_trim1:ana_mux_trim4_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim4_r_p_st, fbist_page_read_trim1:ana_mux_trim4_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_MUX_TRIM4); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim4_w_n_st, fbist_page_prog_trim1:ana_mux_trim4_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim4_r_n_st, fbist_page_read_trim1:ana_mux_trim4_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************ANA_MUX_TRIM5**************************
    CALL_MACRO write_pat_temp_arry(REG_ANA_MUX_TRIM5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim5_w_p_st, fbist_page_prog_trim1:ana_mux_trim5_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim5_r_p_st, fbist_page_read_trim1:ana_mux_trim5_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(REG_ANA_MUX_TRIM5); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_trim1:ana_mux_trim5_w_n_st, fbist_page_prog_trim1:ana_mux_trim5_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_trim1:ana_mux_trim5_r_n_st, fbist_page_read_trim1:ana_mux_trim5_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_FT:START,fbist_page_erase_FT:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_FT:START,fbist_page_prog_FT:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_FT:START,fbist_page_read_FT:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_option0:START,fbist_page_erase_option0:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_option0_PA14_CLK:START,fbist_page_prog_option0_PA14_CLK:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_option0_PA14_CLK:START,fbist_page_read_option0_PA14_CLK:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_option1:START,fbist_page_erase_option1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_option1:START,fbist_page_prog_option1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_option1:START,fbist_page_read_option1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_trim0:START,fbist_page_erase_trim0:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_trim0:START,fbist_page_prog_trim0:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_trim0:START,fbist_page_read_trim0:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_trim1:START,fbist_page_erase_trim1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_trim1:START,fbist_page_prog_trim1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_trim1:START,fbist_page_read_trim1:END,1,TS_5MHZ); 

	//RUN_PATTERN(fbist_page_erase_factory23:START,fbist_page_erase_factory23:END,1,TS_5MHZ); 

	//RUN_PATTERN(fbist_page_prog_factory23:START,fbist_page_prog_factory23:END,1,TS_5MHZ); 

	//RUN_PATTERN(fbist_page_read_factory23:START,fbist_page_read_factory23:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF();
	
	
	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 
	
	RUN_PATTERN(fbist_page_erase_user0:START,fbist_page_erase_user0:END,1,TS_5MHZ);
	RUN_PATTERN(fbist_page_erase_user1:START,fbist_page_erase_user1:END,1,TS_5MHZ);
	
	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 19;
@@END_PLAN

@@PLAN Vref0P8_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vref0P8_Verify; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);
	
	RUN_PATTERN(enter_tp_gpio_mode:START,enter_tp_gpio_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vref0p8_verify_mode:START,enter_vref0p8_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FI(PA9, 0uA, E1, I1);
    LOGIC_PPMU_MV(PA9, DOWN_LIMIT=0.792V, UP_LIMIT=0.808V, MEAS_LOOP=8, AVG , LOG_ALIAS=vref0p8_verify, LOG_UNIT=V);

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA9, 0V,  E1, I1);
    LOGIC_PPMU_FI(PA9, 0uA, E1, I1);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 20;
@@END_PLAN

@@PLAN Vrefint_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefint_Verify; 

	C_ASSIGN(GB6,0); // verifyValue = GB6

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);
	
	RUN_PATTERN(enter_tp_gpio_mode:START,enter_tp_gpio_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefint_verify_mode:START,enter_vrefint_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FI(PA9, 0uA, E1, I1);
    LOGIC_PPMU_MV(PA9, DOWN_LIMIT=1.18V, UP_LIMIT=1.22V, MEAS_LOOP=8, AVG , LOG_ALIAS=vrefint_verify, LOG_UNIT=V);
	C_ASSIGN(GB6,PA9);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
        VREFINT_W[T_SOCKET]=(int)(GB[5+T_SOCKET*64]*1000+0.5);
        VREFINT_W[T_SOCKET]=((VREFINT_W[T_SOCKET]/1000)%10)*4096+((VREFINT_W[T_SOCKET]/100)%10)*256+((VREFINT_W[T_SOCKET]/10)%10)*16+(VREFINT_W[T_SOCKET]%10);
	}

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA9, 0V,  E1, I1);
    LOGIC_PPMU_FI(PA9, 0uA, E1, I1);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 20;
@@END_PLAN

@@PLAN Iref1U_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Iref1U_Verify; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);
	
	RUN_PATTERN(enter_tp_gpio_mode:START,enter_tp_gpio_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_iref1u_verify_mode:START,enter_iref1u_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FV(PA9, 0V,  E1, I1);
    LOGIC_PPMU_MI(PA9, DOWN_LIMIT=-1.09uA, UP_LIMIT=-0.91uA, MEAS_LOOP=8, AVG , LOG_ALIAS=iref1u_verify, LOG_UNIT=uA);

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA9, 0V,  E1, I1);
    LOGIC_PPMU_FI(PA9, 0uA, E1, I1);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 22;
@@END_PLAN

@@PLAN Ts_30C_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Ts_30C_Verify; 

	C_ASSIGN(GB6,0); // verifyValue = GB6

	C_ASSIGN(GB7,0); // TsValue = GB7

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);
	
	RUN_PATTERN(enter_tp_gpio_mode:START,enter_tp_gpio_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_ts_30c_verify_mode:START,enter_ts_30c_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FI(PA9, 0uA, E1, I1);
	WAIT(1MS);
    LOGIC_PPMU_MV(PA9, DOWN_LIMIT=0.746V, UP_LIMIT=0.774V, MEAS_LOOP=8, AVG , LOG_ALIAS=ts_30c_verify, LOG_UNIT=V);
	C_ASSIGN(GB6,PA9);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
        GB[6+T_SOCKET*64]=(int)(GB[5+T_SOCKET*64]/3.3*4096);
	}

	C_COMPARE(GB7, DOWN_LIMIT=850, UP_LIMIT=1100, LOG_ALIAS=ts_30C_value);

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA9, 0V,  E1, I1);
    LOGIC_PPMU_FI(PA9, 0uA, E1, I1);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 23;
@@END_PLAN

@@PLAN Mr_Vddd_Dc_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Mr_Vddd_Dc_Verify; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);
	
	RUN_PATTERN(enter_tp_gpio_mode:START,enter_tp_gpio_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_mr_vddd_dc_verify_mode:START,enter_mr_vddd_dc_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FI(PA9, 0uA, E1, I1);
    LOGIC_PPMU_MV(PA9, DOWN_LIMIT=1.182V, UP_LIMIT=1.218V, MEAS_LOOP=8, AVG , LOG_ALIAS=mr_vddd_dc_verify, LOG_UNIT=V);

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA9, 0V,  E1, I1);
    LOGIC_PPMU_FI(PA9, 0uA, E1, I1);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 24;
@@END_PLAN


@@PLAN Pdr_Verify
	SITE_SEQUENCE      = OFF;
	GO_THROUGH				 = ON;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Pdr_Verify; 
		
	int pdrVerifyflag[MAX_SITE];

	CALL_MACRO POWER_ON(_C_VCC_TYP);
  
	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_pdr_verify:START,enter_pdr_verify:END,1,TS_5MHZ); 
	
	
	CALL_MACRO POWER_ON_SHMOO(_C_VCC_PDR_MAX);
	
	
	RUN_PATTERN(read_status_mode:START,read_status_mode:END,1,TS_5MHZ);
	
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                                                                                               
	{
		pdrVerifyflag[T_SOCKET]=0;     
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		if(Sys_DriverResult[T_SOCKET]!=0)pdrVerifyflag[T_SOCKET]=1;
	} 
	
	CALL_MACRO POWER_ON_SHMOO(_C_VCC_PDR_MIN);
	
	RUN_PATTERN(read_status_mode:START,read_status_mode:END,1,TS_5MHZ);
	
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                                                                                               
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		if(Sys_DriverResult[T_SOCKET]==0)pdrVerifyflag[T_SOCKET]=1;
		SYS_SetTestResult(PASS,T_SOCKET);
	}
	
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                                                                                               
	{
		if(pdrVerifyflag[T_SOCKET]==1)SYS_SetTestResult(FAIL,T_SOCKET);
		else SYS_SetTestResult(PASS,T_SOCKET);
	}
	
	CALL_MACRO POWER_OFF();
	
	CONDITION
		IF_FAIL 
		REJECT_BIN = 7;
@@END_PLAN


@@PLAN Vrefbuf1P024_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf1P024_Verify; 

	C_ASSIGN(GB6,0); // verifyValue = GB6

	//CALL_MACRO POWER_ON(_C_VCC_MAX);
	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_MAX);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf1p024_verify_mode:START,enter_vrefbuf1p024_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
    WAIT(2mS);
    RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(1mS);
		
    LOGIC_PPMU_MV(PA0, DOWN_LIMIT=1.019V, UP_LIMIT=1.029V, MEAS_LOOP=8, AVG , LOG_ALIAS=vrefbuf1p024_verify, LOG_UNIT=V);
    
    RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);

	C_ASSIGN(GB6,PA0);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
        VREFBUF1P024_W[T_SOCKET]=(int)(GB[5+T_SOCKET*64]*1000+0.5);
        VREFBUF1P024_W[T_SOCKET]=((VREFBUF1P024_W[T_SOCKET]/1000)%10)*4096+((VREFBUF1P024_W[T_SOCKET]/100)%10)*256+((VREFBUF1P024_W[T_SOCKET]/10)%10)*16+(VREFBUF1P024_W[T_SOCKET]%10);
	}

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA0, 0V,  E1, I1);
    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);

	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 52;
@@END_PLAN

@@PLAN Vrefbuf2P048_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf2P048_Verify; 

	C_ASSIGN(GB6,0); // verifyValue = GB6

	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_MAX);
	
	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf2p048_verify_mode:START,enter_vrefbuf2p048_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
    WAIT(2mS);
    RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(1mS);
		
    LOGIC_PPMU_MV(PA0, DOWN_LIMIT=2.038V, UP_LIMIT=2.058V, MEAS_LOOP=8, AVG , LOG_ALIAS=vrefbuf2p048_verify, LOG_UNIT=V);
    
    RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);

	C_ASSIGN(GB6,PA0);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
        VREFBUF2P048_W[T_SOCKET]=(int)(GB[5+T_SOCKET*64]*1000+0.5);
        VREFBUF2P048_W[T_SOCKET]=((VREFBUF2P048_W[T_SOCKET]/1000)%10)*4096+((VREFBUF2P048_W[T_SOCKET]/100)%10)*256+((VREFBUF2P048_W[T_SOCKET]/10)%10)*16+(VREFBUF2P048_W[T_SOCKET]%10);
	}

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA0, 0V,  E1, I2);
    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);

	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 52;
@@END_PLAN

@@PLAN Vrefbuf2P5_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf2P5_Verify; 

	C_ASSIGN(GB6,0); // verifyValue = GB6

	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_MAX);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf2p5_verify_mode:START,enter_vrefbuf2p5_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
    WAIT(2mS);
    RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(1mS);
		
    LOGIC_PPMU_MV(PA0, DOWN_LIMIT=2.487V, UP_LIMIT=2.513V, MEAS_LOOP=8, AVG , LOG_ALIAS=vrefbuf2p5_verify, LOG_UNIT=V);
    
    RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);
	

	C_ASSIGN(GB6,PA0);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
        VREFBUF2P5_W[T_SOCKET]=(int)(GB[5+T_SOCKET*64]*1000+0.5);
        VREFBUF2P5_W[T_SOCKET]=((VREFBUF2P5_W[T_SOCKET]/1000)%10)*4096+((VREFBUF2P5_W[T_SOCKET]/100)%10)*256+((VREFBUF2P5_W[T_SOCKET]/10)%10)*16+(VREFBUF2P5_W[T_SOCKET]%10);
	}

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA0, 0V,  E1, I2);
    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);

	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 52;
@@END_PLAN

@@PLAN Vrefbuf2P9_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf2P9_Verify; 

	C_ASSIGN(GB6,0); // verifyValue = GB6

	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_MAX);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf2p9_verify_mode:START,enter_vrefbuf2p9_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);
    WAIT(2mS);
    RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(1mS);
		
    LOGIC_PPMU_MV(PA0, DOWN_LIMIT=2.885V, UP_LIMIT=2.914V, MEAS_LOOP=8, AVG , LOG_ALIAS=vrefbuf2p9_verify, LOG_UNIT=V);
    
    RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);
	

	  C_ASSIGN(GB6,PA0);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
        VREFBUF2P9_W[T_SOCKET]=(int)(GB[5+T_SOCKET*64]*1000+0.5);
        VREFBUF2P9_W[T_SOCKET]=((VREFBUF2P9_W[T_SOCKET]/1000)%10)*4096+((VREFBUF2P9_W[T_SOCKET]/100)%10)*256+((VREFBUF2P9_W[T_SOCKET]/10)%10)*16+(VREFBUF2P9_W[T_SOCKET]%10);
	}

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA0, 0V,  E1, I2);
    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);

	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 52;
@@END_PLAN

@@PLAN Vrefbuf4P096_Verify
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Vrefbuf4P096_Verify; 

	C_ASSIGN(GB6,0); // verifyValue = GB6

	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_MAX);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(enter_vrefbuf4p096_verify_mode:START,enter_vrefbuf4p096_verify_mode:END,1,TS_5MHZ); 

    LOGIC_PPMU_FI(PA0, 0uA, E2, I1);
    RUN_PATTERN(fbist_erase_main_1st_page:START,fbist_erase_main_1st_page:pe_1,1,TS_5MHZ);
	WAIT(1mS);
		
    LOGIC_PPMU_MV(PA0, DOWN_LIMIT=4.0V, UP_LIMIT=4.2V, MEAS_LOOP=8, AVG , LOG_ALIAS=vrefbuf4p096_verify, LOG_UNIT=V);
    
    RUN_PATTERN(fbist_erase_main_1st_page:pe_1,fbist_erase_main_1st_page:END,1,TS_5MHZ);
    
	C_ASSIGN(GB6,PA0);

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
        VREFBUF4P096_W[T_SOCKET]=(int)(GB[5+T_SOCKET*64]*1000+0.5);
        VREFBUF4P096_W[T_SOCKET]=((VREFBUF4P096_W[T_SOCKET]/1000)%10)*4096+((VREFBUF4P096_W[T_SOCKET]/100)%10)*256+((VREFBUF4P096_W[T_SOCKET]/10)%10)*16+(VREFBUF4P096_W[T_SOCKET]%10);
	}

	RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ); 

    //LOGIC_PPMU_FV(PA0, 0V,  E1, I2);
    LOGIC_PPMU_FI(PA0, 0uA, E1, I1);

	CALL_MACRO POWER_VREFBUF_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 52;
@@END_PLAN

@@PLAN PWR_CP1_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = PWR_CP1_Test; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(PWR_V01_01_CP1:START,PWR_V01_01_CP1:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF();

	CALL_MACRO POWER_ON(_C_VCC_TYP);
	WAIT(5MS);
	RUN_PATTERN(PA13_1010_5mS:START,PA13_1010_5mS:END,1,VIH_5MHZ); 
	WAIT(500MS);

	RUN_PATTERN(PA11PA13_Cmp_HH:START,PA11PA13_Cmp_HH:END,1,VIH_5MHZ); 
  
	CALL_MACRO POWER_OFF();
			
	CONDITION
		IF_FAIL 
		REJECT_BIN = 56;
@@END_PLAN


@@PLAN SRAM_CKB_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = SRAM_CKB_Test; 
  
	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(SRAM_V02_06_CKB:START,SRAM_V02_06_CKB:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF();

	CALL_MACRO POWER_ON(_C_VCC_TYP);
	WAIT(5MS);

	RUN_PATTERN(PA13_1010_5mS:START,PA13_1010_5mS:END,1,VIH_5MHZ); 
	WAIT(500MS);

	RUN_PATTERN(PA0_01_5mS:START,PA0_01_5mS:END,1,VIH_5MHZ); 
	WAIT(100MS);  

	RUN_PATTERN(PA11PA13_Cmp_HH:START,PA11PA13_Cmp_HH:END,1,VIH_5MHZ); 

	CALL_MACRO POWER_OFF();
			
	CONDITION
		IF_FAIL 
		REJECT_BIN = 57;
@@END_PLAN

@@PLAN FLASH_RWW_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = FLASH_RWW_Test; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(FLASH_RWW_V01_02:START,FLASH_RWW_V01_02:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF();

	CALL_MACRO POWER_ON(_C_VCC_TYP);
	WAIT(5MS);

	RUN_PATTERN(PA13_1010_5mS:START,PA13_1010_5mS:END,1,VIH_5MHZ); 
	WAIT(400MS);

	RUN_PATTERN(PA11PA13_Cmp_HH:START,PA11PA13_Cmp_HH:END,1,VIH_5MHZ); 

	CALL_MACRO POWER_OFF();
			
	CONDITION
		IF_FAIL 
		REJECT_BIN = 58;
@@END_PLAN


@@PLAN FLASH_160M_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = FLASH_160M_Test; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(FLASH_V01_02_160M:START,FLASH_V01_02_160M:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF();

	CALL_MACRO POWER_ON(_C_VCC_TYP);
	WAIT(5MS);

	RUN_PATTERN(PA13_1010_5mS:START,PA13_1010_5mS:END,1,VIH_5MHZ); 
	WAIT(500MS);

	RUN_PATTERN(PA11PA13_Cmp_HH:START,PA11PA13_Cmp_HH:END,1,VIH_5MHZ); 

	CALL_MACRO POWER_OFF();
			
	CONDITION
		IF_FAIL 
		REJECT_BIN = 58;
@@END_PLAN


@@PLAN Down_load_test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Down_load_test;

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	WAIT(1MS);
	RUN_PATTERN(Intergration_V01_11:START,Intergration_V01_11:END,1,TS_5MHZ);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
		REJECT_BIN =14;
@@END_PLAN



@@PLAN Clock_check_Test
	SITE_SEQUENCE      = OFF;
	//GO_THROUGH         = ON;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Clock_check_Test;
	CALL_MACRO POWER_ON(_C_VCC_TYP);

	/////////////////////////////////HSI_8M_D128//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_HSI_8_PA4_MCO:START,PT104_HSI_8_PA4_MCO:END,1,TS_5MHZ);

	LOGIC_SET_CMP_LEVEL(PA4, 2V, 2V, VR1);
	LOGIC_TMU_STARTPIN(PA4, VOH, POS);  // Should use VOH for STARTPIN
	LOGIC_TMU_STOPPIN(PA4, VOL, POS);  // Should use VOL for STARTPIN
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=128, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=62.1875KHZ, UP_LIMIT=62.8125KHZ, TIME_OUT=50ms,LOG_ALIAS=HSI_check_8M,LOG_UNIT=Hz, BinNo=15);


	/////////////////////////////////HSI_16M_D128//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_HSI_16_PA4_MCO:START,PT104_HSI_16_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=124.375KHZ, UP_LIMIT=125.625KHZ, TIME_OUT=50ms,LOG_ALIAS=HSI_check_16M,LOG_UNIT=Hz, BinNo=15);


	/////////////////////////////////HSI_24M_D128//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_HSI_24_PA4_MCO:START,PT104_HSI_24_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);
	WAIT(3MS);
	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=186.5625KHZ, UP_LIMIT=188.4375KHZ, TIME_OUT=50ms,LOG_ALIAS=HSI_check_24M,LOG_UNIT=Hz, BinNo=15);

	/////////////////////////////////HSI_48M_D128//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_HSI_48_PA4_MCO:START,PT104_HSI_48_PA4_MCO:END,1,TS_5MHZ);

	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=373.125KHZ, UP_LIMIT=376.875KHZ, TIME_OUT=50ms,LOG_ALIAS=HSI_check_48M,LOG_UNIT=Hz, BinNo=15);
	
	/////////////////////////////////HSE_BYPASS_32M_D128//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_HSE_BYPASS_PA4_MCO:START,PT104_HSE_BYPASS_PA4_MCO:END,1,TS_5MHZ);
	LOGIC_SET_FREE_RUN_CLOCK_PIN(PD0,32000000);  //HSE

	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=248KHZ, UP_LIMIT=251KHZ, TIME_OUT=50ms,LOG_ALIAS=HSE_BYPASS_DIV128_check,LOG_UNIT=Hz);
	LOGIC_SET_FREE_RUN_CLOCK_PIN(NULL,32000000);
	
	/////////////////////////////////LSE_BYPASS_32K_D1//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_LSE_BYPASS_PA4_MCO:START,PT104_LSE_BYPASS_PA4_MCO:END,1,TS_5MHZ);
	RUN_PATTERN(PC14_37KHZ:START,PC14_37KHZ:END,1,32768HZ); 	

	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=32.70KHZ, UP_LIMIT=32.84KHZ, TIME_OUT=50ms,LOG_ALIAS=LSE_BYPASS_DIV1_check,LOG_UNIT=Hz);
	
	LOGIC_CLEAR_CONT( );
	
	/////////////////////////////////LSE_32K_D1//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_LSE_PA4_MCO:START,PT104_LSE_PA4_MCO:END,1,TS_5MHZ);
	
	IO_CLOSE_USER_RELAY("UR_OSC32",CONNECT_MODE,WAIT=1MS);
	
	WAIT(200MS);

	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=32.70KHZ, UP_LIMIT=32.84KHZ, TIME_OUT=50ms,LOG_ALIAS=LSE_DIV1_check,LOG_UNIT=Hz);

	/////////////////////////////////HSE_4M_D128//////////////////////////////////////////////////////////
	RUN_PATTERN(PT104_HSE_PA4_MCO:START,PT104_HSE_PA4_MCO:END,1,TS_5MHZ);
	
	IO_CLOSE_USER_RELAY("UR_OSC",CONNECT_MODE,WAIT=1MS);
	
	WAIT(10MS);
	 
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=31KHZ, UP_LIMIT=31.3125KHZ, TIME_OUT=50ms,LOG_ALIAS=HSE_4M_DIV128_check,LOG_UNIT=Hz);
	/////////////////////////////////HSE_32M_D128//////////////////////////////////////////////////////////
	IO_CLOSE_USER_RELAY("UR_4M_32M",CONNECT_MODE,WAIT=1MS); 
	
	WAIT(10MS);

	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=248KHZ, UP_LIMIT=251KHZ, TIME_OUT=50ms,LOG_ALIAS=HSE_32M_DIV128_check,LOG_UNIT=Hz);


	IO_CLOSE_USER_RELAY(NULL,CONNECT_MODE,WAIT=1MS); 
	
	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
		REJECT_BIN =24;
@@END_PLAN

@@PLAN PLL_check
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = PLL_check;

	///////////////PLL_HSI8_PLLX6_d128//////////////////////
	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(PT104_PLL_8_X6_PA4_MCO:START,PT104_PLL_8_X6_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_SET_CMP_LEVEL(PA4, 2V, 2V, VR1);

	LOGIC_TMU_STARTPIN(PA4, VOH, POS);  // Should use VOH for STARTPIN
	LOGIC_TMU_STOPPIN(PA4, VOL, POS);  // Should use VOL for STARTPIN
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=0.3731MHZ, UP_LIMIT=0.3768MHZ, TIME_OUT=50ms,LOG_ALIAS=PLLX6_HSI8_DIV128_check,LOG_UNIT=Hz);

	///////////////PLL_HSI8_PLLX9_d128//////////////////////
	
	RUN_PATTERN(PT104_PLL_8_X9_PA4_MCO:START,PT104_PLL_8_X9_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=0.5597MHZ, UP_LIMIT=0.5653MHZ, TIME_OUT=50ms,LOG_ALIAS=PLLX9_HSI8_DIV128_check,LOG_UNIT=Hz);


	///////////////PLL_HSI24_PLLX2_d128//////////////////////
	RUN_PATTERN(PT104_PLL_16_X3_PA4_MCO:START,PT104_PLL_16_X3_PA4_MCO:END,1,TS_5MHZ);

	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=0.3731MHZ, UP_LIMIT=0.3768MHZ, TIME_OUT=50ms,LOG_ALIAS=PLLX3_HSI16_DIV128_check,LOG_UNIT=Hz);

	///////////////PLL_HSI24_PLLX2_d128//////////////////////
	
	RUN_PATTERN(PT104_PLL_24_X2_PA4_MCO:START,PT104_PLL_24_X2_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=0.3731MHZ, UP_LIMIT=0.3768MHZ, TIME_OUT=50ms,LOG_ALIAS=PLLX2_HSI24_DIV128_check,LOG_UNIT=Hz);


	///////////////PLL_HSI24_PLLX3_d128//////////////////////
	
	RUN_PATTERN(PT104_PLL_24_X3_PA4_MCO:START,PT104_PLL_24_X3_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=0.5597MHZ, UP_LIMIT=0.5653MHZ, TIME_OUT=50ms,LOG_ALIAS=PLLX3_HSI24_DIV128_check,LOG_UNIT=Hz);

	///////////////PLL_HSI16_PLLX8_d128//////////////////////
	
	RUN_PATTERN(PT104_PLL_16_X8_PA4_MCO:START,PT104_PLL_16_X8_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=0.995MHZ, UP_LIMIT=1.005MHZ, TIME_OUT=50ms,LOG_ALIAS=PLLX8_HSI16_DIV128_check,LOG_UNIT=Hz);


	///////////////PLL_HSI24_PLLX6_d128//////////////////////
	
	RUN_PATTERN(PT104_PLL_24_X6_PA4_MCO:START,PT104_PLL_24_X6_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=1.119MHZ, UP_LIMIT=1.131MHZ, TIME_OUT=50ms,LOG_ALIAS=PLLX6_HSI24_DIV128_check,LOG_UNIT=Hz);

	///////////////PLL_HSI48_PLLX3_d128//////////////////////
	
	RUN_PATTERN(PT104_PLL_48_X3_PA4_MCO:START,PT104_PLL_48_X3_PA4_MCO:END,1,TS_5MHZ);
	
	LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

	LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=1.119MHZ, UP_LIMIT=1.131MHZ, TIME_OUT=50ms,LOG_ALIAS=PLLX3_HSI48_DIV128_check,LOG_UNIT=Hz);


	///////////////PLL_HSE32_PLLX4_d128//////////////////////
	pin_check = checkPortBit(2,0x14,0x40);
	if(pin_check == 1)
	{
		RUN_PATTERN(PT104_PLL_HSE_X4_PA4_MCO:START,PT104_PLL_HSE_X4_PA4_MCO:END,1,TS_5MHZ);
		LOGIC_SET_FREE_RUN_CLOCK_PIN(PD0,32000000);  //HSE
		LOGIC_TMU_SET_AND_START(CMD_TRIG, NULL, AVG=1000, HYS_ON);

		LOGIC_TMU_MEAS_FREQ(DOWN_LIMIT=0.995MHZ, UP_LIMIT=1.005MHZ, TIME_OUT=50ms,LOG_ALIAS=PLLX4_HSE32_DIV128_check,LOG_UNIT=Hz);
		LOGIC_SET_FREE_RUN_CLOCK_PIN(NULL,32000000);
	}
	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
		LOOP_UNTIL_PASS_COUNT=1;
		REJECT_BIN =16;
		END_LOOP
@@END_PLAN


@@PLAN PVD_Test
	SITE_SEQUENCE      = OFF;
	GO_THROUGH         = ON;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = PVD_Test;

	double pvd_v[8][4]={{0.0,0.0,0.0,0.0},{2.88,2.62,2.72,2.98},{3.08,2.72,2.82,3.18},{3.28,2.92,3.07,3.43},{3.73,3.37,3.47,3.83},{3.98,3.62,3.72,4.13},{4.23,3.87,3.97,4.33},{4.48,4.12,4.22,4.58}};
	int pvd_snd[2]={1,7};
	char _C_snd_st[100],_C_snd_sp[100];

	for(int item=0;item<2;item++)
	{
		CALL_MACRO POWER_ON(_C_VCC_MAX);

		RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);

		RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);

		RUN_PATTERN(Trigger_Num:s014_st,Trigger_Num:s014_sp,1,VIH_5MHZ);

		sprintf(_C_snd_st,"Trigger_Num:s%03d_st",pvd_snd[item]);
		sprintf(_C_snd_sp,"Trigger_Num:s%03d_sp",pvd_snd[item]);
		RUN_PATTERN(_C_snd_st,_C_snd_sp,1,VIH_5MHZ);
		
		WRITELN(_C_snd_st);

		CALL_MACRO POWER_ON_SHMOO(pvd_v[pvd_snd[item]][0]);
		RUN_PATTERN(PA13PA14_Compare_HH:START,PA13PA14_Compare_HH:END,1,VIH_5MHZ);

		for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                                                                                                
		{     
			if (Sys_ActiveSite[T_SOCKET] == 0)continue;
			if(Sys_DriverResult[T_SOCKET]>0.5)SYS_SetTestResult(PASS,T_SOCKET);
			else SYS_SetTestResult(FAIL,T_SOCKET);
		} 

		CALL_MACRO POWER_ON_SHMOO(pvd_v[pvd_snd[item]][1]);
		RUN_PATTERN(PA13PA14_Compare_HH:START,PA13PA14_Compare_HH:END,1,VIH_5MHZ);

		CALL_MACRO POWER_ON_SHMOO(pvd_v[pvd_snd[item]][2]);
		RUN_PATTERN(PA13PA14_Compare_LL:START,PA13PA14_Compare_LL:END,1,VIH_5MHZ);

		for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                                                                                               
		{     
			if (Sys_ActiveSite[T_SOCKET] == 0)continue;
			if(Sys_DriverResult[T_SOCKET]>0.5)SYS_SetTestResult(PASS,T_SOCKET);
			else SYS_SetTestResult(FAIL,T_SOCKET);
		} 

		CALL_MACRO POWER_ON_SHMOO(pvd_v[pvd_snd[item]][3]);
		RUN_PATTERN(PA13PA14_Compare_LL:START,PA13PA14_Compare_LL:END,1,VIH_5MHZ);

		CALL_MACRO POWER_OFF();
	}

	CONDITION
	IF_FAIL
	REJECT_BIN = 12;
@@END_PLAN



@@PLAN RCC_Test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = RCC_Test;
	pin_check = checkPortBit(2,0x40,0x3E);
	if(pin_check==1)
	{
		CALL_MACRO POWER_ON(_C_VCC_TYP); 
		
		RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
		RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
		RUN_PATTERN(Trigger_Num:s016_st,Trigger_Num:s016_sp,1,VIH_5MHZ);
		
		LOGIC_SET_FREE_RUN_CLOCK_PIN(PD0,24000000);
		RUN_PATTERN(PC14_37KHZ:START,PC14_37KHZ:END,1,32768HZ);

		WAIT(200MS);    	

		LOGIC_CLEAR_CONT( );
		LOGIC_SET_FREE_RUN_CLOCK_PIN(NULL,24000000);
		WAIT(5MS); 

		RUN_PATTERN(PA13PA14_Compare_HH:START,PA13PA14_Compare_HH:END,1,VIH_5MHZ);

		CALL_MACRO POWER_OFF();
	}
	CONDITION
		IF_FAIL
			REJECT_BIN =32; 
    
@@END_PLAN

@@PLAN RTC_Test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = RTC_Test;
	pin_check = checkPortBit(2,0x40,0x3E);
	if(pin_check==1)
	{
		CALL_MACRO POWER_ON(_C_VCC_TYP); 
		
		RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
		RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
		RUN_PATTERN(Trigger_Num:s017_st,Trigger_Num:s017_sp,1,VIH_5MHZ);

		RUN_PATTERN(Trigger_Num:s003_st,Trigger_Num:s003_sp,1,VIH_5MHZ);	
		LOGIC_SET_FREE_RUN_CLOCK_PIN(PD0,24000000);
		RUN_PATTERN(PC14_37KHZ:START,PC14_37KHZ:END,1,32768HZ);

		WAIT(200MS);    	

		LOGIC_CLEAR_CONT( );
		LOGIC_SET_FREE_RUN_CLOCK_PIN(NULL,24000000);
		WAIT(5MS); 

		RUN_PATTERN(PA13PA14_Compare_HH:START,PA13PA14_Compare_HH:END,1,VIH_5MHZ);

		CALL_MACRO POWER_OFF();
	}
	CONDITION
		IF_FAIL
			REJECT_BIN =32; 
    
@@END_PLAN

@@PLAN Exti_Test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Exti_Test;

	CALL_MACRO POWER_ON(_C_VCC_TYP); 
	
	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s020_st,Trigger_Num:s020_sp,1,VIH_5MHZ);

	RUN_PATTERN(Trigger_Num:s005_st,Trigger_Num:s005_sp,1,VIH_5MHZ);

	RUN_PATTERN(Trigger_Num:s064_st,Trigger_Num:s064_sp,1,VIH_5MHZ);//PD0
	RUN_PATTERN(Trigger_Num:s017_st,Trigger_Num:s017_sp,1,VIH_5MHZ);//PA1
	RUN_PATTERN(Trigger_Num:s018_st,Trigger_Num:s018_sp,1,VIH_5MHZ);//PA2
	RUN_PATTERN(Trigger_Num:s024_st,Trigger_Num:s024_sp,1,VIH_5MHZ);//PA8
	RUN_PATTERN(Trigger_Num:s031_st,Trigger_Num:s031_sp,1,VIH_5MHZ);//PA15
	
	RUN_PATTERN(Exti_HL:START,Exti_HL:END,1,VIH_5MHZ);

	RUN_PATTERN(PA13PA14_Compare_HH:START,PA13PA14_Compare_HH:END,1,VIH_5MHZ);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =32; 
    
@@END_PLAN

@@PLAN Iwdg_Test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Iwdg_Test;

	CALL_MACRO POWER_ON(_C_VCC_TYP); 
	
	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s021_st,Trigger_Num:s021_sp,1,VIH_5MHZ);

	RUN_PATTERN(Trigger_Num:s004_st,Trigger_Num:s004_sp,1,VIH_5MHZ);
	
	WAIT(50MS);
	
	RUN_PATTERN(PA13PA14_Compare_HH:START,PA13PA14_Compare_HH:END,1,VIH_5MHZ);
	
	CALL_MACRO POWER_OFF();
	CALL_MACRO POWER_ON(_C_VCC_TYP);
	
	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s021_st,Trigger_Num:s021_sp,1,VIH_5MHZ);

	RUN_PATTERN(Trigger_Num:s003_st,Trigger_Num:s003_sp,1,VIH_5MHZ);
	
	WAIT(50MS);
	
	CALL_MACRO POWER_OFF();
	CALL_MACRO POWER_ON(_C_VCC_TYP);
	
	WAIT(600MS);

	RUN_PATTERN(PA13PA14_Compare_LH:START,PA13PA14_Compare_LH:END,1,VIH_5MHZ);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =32; 
    
@@END_PLAN

@@PLAN Hsi_Setup_Test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Hsi_Setup_Test;

	CALL_MACRO POWER_ON(_C_VCC_TYP); 
	
	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s021_st,Trigger_Num:s021_sp,1,VIH_5MHZ);

	RUN_PATTERN(Trigger_Num:s004_st,Trigger_Num:s004_sp,1,VIH_5MHZ);
	
	RUN_PATTERN(100KHZ_PA8:START,100KHZ_PA8:END,1,VIH_5MHZ); 

	RUN_PATTERN(PA0_Force_1_0:START,PA0_Force_1_0:END,1,VIH_5MHZ); 	
	
	WAIT(70MS);

	RUN_PATTERN(PA13PA14_Compare_HH:START,PA13PA14_Compare_HH:END,1,VIH_5MHZ);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =32; 
    
@@END_PLAN

@@PLAN Lsi_Iwdg_Test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Lsi_Iwdg_Test;

	CALL_MACRO POWER_ON(_C_VCC_TYP); 
	
	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s012_st,Trigger_Num:s012_sp,1,VIH_5MHZ);	
	
	WAIT(100MS);

	RUN_PATTERN(PA13PA14_Compare_HH:START,PA13PA14_Compare_HH:END,1,VIH_5MHZ);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =32; 
    
@@END_PLAN

@@PLAN Lptim_Test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Lptim_Test;

	CALL_MACRO POWER_ON(_C_VCC_TYP); 
	
	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s022_st,Trigger_Num:s022_sp,1,VIH_5MHZ);	
	
	WAIT(10MS);
	
	RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);

	WAIT(5MS);

	RUN_PATTERN(PA13PA14_Compare_HH:START,PA13PA14_Compare_HH:END,1,VIH_5MHZ);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =32; 
    
@@END_PLAN



@@PLAN Power_test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Power_test;
	
	//////////////////////////////STOP0///////////////////////////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s013_st,Trigger_Num:s013_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);// MR/LPR
	RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);// NORMAL
	RUN_PATTERN(Trigger_Num:s002_st,Trigger_Num:s002_sp,1,VIH_5MHZ);// SLEEP/STOP/STANDBY
	LOGIC_FORCE_DPS(VCC, _C_VCC_MAX, 2.5MA, I4, WAIT=3MS);
	WAIT(100MS);
	LOGIC_DPS_MI(VCC, DOWN_LIMIT=0.5UA,UP_LIMIT=2500UA, MEAS_LOOP=100,AVG);
	C_ASSIGN(GB30, VCC);
	C_MUL(GB30, 1000000);
	C_COMPARE(GB30, DOWN_LIMIT=0.5, UP_LIMIT=2500, UNIT=UA, LOG_ALIAS=STOP0, LOG_UNIT=uA);
	//C_ASSIGN(GB31, GB30);
	
	
	CALL_MACRO POWER_OFF();
	
	//////////////////////////////STOP1///////////////////////////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s013_st,Trigger_Num:s013_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s002_st,Trigger_Num:s002_sp,1,VIH_5MHZ);// MR/LPR
	RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);// NORMAL
	RUN_PATTERN(Trigger_Num:s002_st,Trigger_Num:s002_sp,1,VIH_5MHZ);// SLEEP/STOP/STANDBY
	LOGIC_FORCE_DPS(VCC, _C_VCC_MAX, 2.5MA, I4, WAIT=3MS);
	WAIT(100MS);
	LOGIC_DPS_MI(VCC, DOWN_LIMIT=0.5UA,UP_LIMIT=2500UA, MEAS_LOOP=100,AVG);
	C_ASSIGN(GB30, VCC);
	C_MUL(GB30, 1000000);
	C_COMPARE(GB30, DOWN_LIMIT=0.5, UP_LIMIT=2500, UNIT=UA, LOG_ALIAS=STOP1, LOG_UNIT=uA);
	//C_ASSIGN(GB31, GB30);
	
	
	CALL_MACRO POWER_OFF();
	
	//////////////////////////////STANDBY///////////////////////////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s013_st,Trigger_Num:s013_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s002_st,Trigger_Num:s002_sp,1,VIH_5MHZ);// MR/LPR
	RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);// NORMAL
	RUN_PATTERN(Trigger_Num:s003_st,Trigger_Num:s003_sp,1,VIH_5MHZ);// SLEEP/STOP/STANDBY
	LOGIC_FORCE_DPS(VCC, _C_VCC_MAX, 200UA, I3, WAIT=3MS);
	WAIT(100MS);
	LOGIC_DPS_MI(VCC, DOWN_LIMIT=0.5UA,UP_LIMIT=28UA, MEAS_LOOP=100,AVG);
	C_ASSIGN(GB30, VCC);
	C_MUL(GB30, 1000000);
	C_COMPARE(GB30, DOWN_LIMIT=0.5, UP_LIMIT=28, UNIT=UA, LOG_ALIAS=STANDBY, LOG_UNIT=uA);
	C_ASSIGN(GB31, GB30);
	
	
	CALL_MACRO POWER_OFF();
	


	CONDITION
		IF_FAIL
		REJECT_BIN =31;
@@END_PLAN

@@PLAN IO_leakage
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = IO_leakage;

	CALL_MACRO POWER_ON(_C_VCC_MAX);
	RUN_PATTERN(PT104_SWD_Leakage_Test:START,PT104_SWD_Leakage_Test:END,1,TS_5MHZ);

	LOGIC_PPMU_FV(leakage_EVEN,0V, E2, I1);
	LOGIC_PPMU_FV(leakage_ODD,_C_VCC_TYP, E2, I1);
	LOGIC_PPMU_MI(leakage_ODD, DOWN_LIMIT=-250NA,UP_LIMIT=250NA,LOG_ALIAS=IO_leakage_5P5V_[PINGROUP],LOG_UNIT=nA);
	LOGIC_PPMU_MI(leakage_EVEN, DOWN_LIMIT=-250NA,UP_LIMIT=250NA,LOG_ALIAS=IO_leakage_0P0V_[PINGROUP],LOG_UNIT=nA);

	LOGIC_PPMU_FV(leakage_ODD,0V, E2, I1);
	LOGIC_PPMU_FV(leakage_EVEN,_C_VCC_TYP, E2, I1);
	LOGIC_PPMU_MI(leakage_EVEN, DOWN_LIMIT=-250NA,UP_LIMIT=250NA,LOG_ALIAS=IO_leakage_5P5V_[PINGROUP],LOG_UNIT=nA);
	LOGIC_PPMU_MI(leakage_ODD,  DOWN_LIMIT=-250NA,UP_LIMIT=250NA,LOG_ALIAS=IO_leakage_0P0V_[PINGROUP],LOG_UNIT=nA);
	//LOGIC_PPMU_FV(IO_ALLPINS,0V, E2, I1);

	//CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
		REJECT_BIN =22;
@@END_PLAN


@@PLAN IO_Rpd_Rpu
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = IO_Rpd_Rpu;

	CALL_MACRO POWER_ON_SHMOO(_C_VCC_TYP);
	
	RUN_PATTERN(PT104_SWD_RPD_Test:START,PT104_SWD_RPD_Test:END,1,TS_5MHZ);

	LOGIC_PPMU_FV(IO_Rpd_Rpu,0V, E2, I5);
	LOGIC_PPMU_MI(IO_Rpd_Rpu,DOWN_LIMIT=-120UA,UP_LIMIT=-60UA,LOG_ALIAS=IO_Rpd_Rpu_0V_[PINGROUP],LOG_UNIT=UA);

	RUN_PATTERN(PT104_SWD_RPU_Test:START,PT104_SWD_RPU_Test:END,1,TS_5MHZ);

	LOGIC_PPMU_FV(IO_Rpd_Rpu,3.3V, E2, I5);
	LOGIC_PPMU_MI(IO_Rpd_Rpu,DOWN_LIMIT=60UA,UP_LIMIT=120UA,LOG_ALIAS=IO_Rpd_Rpu_3P3_[PINGROUP],LOG_UNIT=UA);

	//LOGIC_PPMU_FV(IO_ALLPINS,0.0V, E2, I5);
	//CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =23;
@@END_PLAN


@@PLAN IO_VOH_2P7V
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = IO_VOH_2P7V;
	
	double _C_Down_Limit = 2.2;
	double _C_Up_Limit   = 2.7;

	////////////VOH test//////////////////
	CALL_MACRO POWER_ON_SHMOO(_C_VCC_2P7V);
	
	RUN_PATTERN(PT104_SWD_VOH_Test:START,PT104_SWD_VOH_Test:END,1,TS_5MHZ);
	
	LOGIC_PPMU_FI(DC1_pins,-8mA,  E2, I7);
	LOGIC_PPMU_MV(DC1_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOH_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC1_pins,0mA,  E2, I2);
	LOGIC_PPMU_FV(DC1_pins,0V, E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC1_pins);


	LOGIC_PPMU_FI(DC2_pins,-8mA,  E2, I7);
	LOGIC_PPMU_MV(DC2_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOH_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC2_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC2_pins);

	LOGIC_PPMU_FI(DC3_pins,-8mA,  E2, I7);
	LOGIC_PPMU_MV(DC3_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOH_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC3_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC3_pins);

	LOGIC_PPMU_FI(DC4_pins,-8mA,  E2, I7);
	LOGIC_PPMU_MV(DC4_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOH_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC4_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC4_pins);

	LOGIC_PPMU_FI(DC5_pins,-8mA,  E2, I7);
	LOGIC_PPMU_MV(DC5_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOH_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC5_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC5_pins);

	LOGIC_PPMU_FI(DC6_pins,-8mA,  E2, I7);
	LOGIC_PPMU_MV(DC6_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOH_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC6_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC6_pins);

	//CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
		REJECT_BIN =24;
@@END_PLAN



@@PLAN IO_VOL_2P7V
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = IO_VOL_2P7V;
	
	double _C_Down_Limit = 0.01;
	double _C_Up_Limit   = 0.4;
	
	////////////VOH test//////////////////
	//CALL_MACRO POWER_ON(_C_VCC_2P7V);
	
	RUN_PATTERN(PT104_SWD_VOL_Test:START,PT104_SWD_VOL_Test:END,1,TS_5MHZ);
	
	LOGIC_PPMU_FI(DC1_pins,8mA,  E2, I7);
	LOGIC_PPMU_MV(DC1_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOL_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC1_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC1_pins);


	LOGIC_PPMU_FI(DC2_pins,8mA,  E2, I7);
	LOGIC_PPMU_MV(DC2_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOL_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC2_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC2_pins);

	LOGIC_PPMU_FI(DC3_pins,8mA,  E2, I7);
	LOGIC_PPMU_MV(DC3_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOL_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC3_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC3_pins);

	LOGIC_PPMU_FI(DC4_pins,8mA,  E2, I7);
	LOGIC_PPMU_MV(DC4_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOL_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC4_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC4_pins);

	LOGIC_PPMU_FI(DC5_pins,8mA,  E2, I7);
	LOGIC_PPMU_MV(DC5_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOL_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC5_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC5_pins);

	LOGIC_PPMU_FI(DC6_pins,8mA,  E2, I7);
	LOGIC_PPMU_MV(DC6_pins, DOWN_LIMIT=_C_Down_Limit,UP_LIMIT=_C_Up_Limit,LOG_ALIAS=IO_VOL_2P7V_[PINGROUP], LOG_UNIT=V);
	LOGIC_PPMU_FI(DC6_pins,0mA,  E2, I2);
	LOGIC_DISCONNECT_PPMU_PIN(DC6_pins);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
		REJECT_BIN =24;
@@END_PLAN

@@PLAN IO_VIL_VIH
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = IO_VIL_VIH;

	////////////////VIH_CASE1///////////////////////
	CALL_MACRO POWER_ON_VIHVIL(_C_VCC_TYP);
	
	RUN_PATTERN(PT104_SWD_VILVIH_Test:START,PT104_SWD_VILVIH_Test:END,1,TS_5MHZ);
	
	LOGIC_DRIVE_PIN(VILVIH_ODD,DRIVE_ENABLE,LOW);
	LOGIC_DRIVE_PIN(VILVIH_EVEN,DRIVE_ENABLE,LOW);
	
	//special_mark
	if(strcmp(Sys_PJ_NAME,"L_PY32F420AC2CT7_25C_V00_50_8SS100_FT.PJ")==0)
	{
		RUN_PATTERN(PT104_VILVIH_CAP_L_C2CT7:START,PT104_VILVIH_CAP_L_C2CT7:END,1,TS_500K);
	}
	else if(strcmp(Sys_PJ_NAME,"Y_PY32F420AR1BTH_25C_V00_50_8SS100_FT.PJ")==0)
	{
		RUN_PATTERN(PT104_VILVIH_CAP_L_R1BTH:START,PT104_VILVIH_CAP_L_R1BTH:END,1,TS_500K);
	}
	if(strcmp(Sys_PJ_NAME,"L_PY32F420AC1CT7_25C_V00_50_8SS100_FT.PJ")==0)
	{
		RUN_PATTERN(PT104_VILVIH_CAP_L_C1CT7:START,PT104_VILVIH_CAP_L_C1CT7:END,1,TS_500K);
	}
	
	LOGIC_DRIVE_PIN(VILVIH_ODD,DRIVE_ENABLE,HIGH);
	LOGIC_DRIVE_PIN(VILVIH_EVEN,DRIVE_ENABLE,HIGH);
	
	//special_mark
	if(strcmp(Sys_PJ_NAME,"L_PY32F420AC2CT7_25C_V00_50_8SS100_FT.PJ")==0)
	{
		RUN_PATTERN(PT104_VILVIH_CAP_H_C2CT7:START,PT104_VILVIH_CAP_H_C2CT7:END,1,TS_500K);
	}
	else if(strcmp(Sys_PJ_NAME,"Y_PY32F420AR1BTH_25C_V00_50_8SS100_FT.PJ")==0)
	{
		RUN_PATTERN(PT104_VILVIH_CAP_H_R1BTH:START,PT104_VILVIH_CAP_H_R1BTH:END,1,TS_500K);
	}
	if(strcmp(Sys_PJ_NAME,"L_PY32F420AC1CT7_25C_V00_50_8SS100_FT.PJ")==0)
	{
		RUN_PATTERN(PT104_VILVIH_CAP_H_C1CT7:START,PT104_VILVIH_CAP_H_C1CT7:END,1,TS_500K);
	}
	
	LOGIC_DRIVE_PIN(VILVIH_ODD,DRIVE_DISABLE);
	LOGIC_DRIVE_PIN(VILVIH_EVEN,DRIVE_DISABLE);
	
	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
		REJECT_BIN =25;
@@END_PLAN
double OPA_OFFSET[MAX_SITE];
@@MACRO write_pat_opa(double* a)
	int offset_temp[MAX_SITE];
	char log_msg[48];
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		offset_temp[T_SOCKET]=fabs((int)((1.65-a[T_SOCKET])*1000000+0.5));
		offset_temp[T_SOCKET]=((offset_temp[T_SOCKET]/1000)%10)*4096+((offset_temp[T_SOCKET]/100)%10)*256+((offset_temp[T_SOCKET]/10)%10)*16+(offset_temp[T_SOCKET]%10);

		if(a[T_SOCKET]>1.65) offset_temp[T_SOCKET]=(offset_temp[T_SOCKET]&0x7FFF)|(1<<15);
		else  offset_temp[T_SOCKET]=(offset_temp[T_SOCKET]&0x7FFF);
		
		GB[0+T_SOCKET*64] = offset_temp[T_SOCKET];
		sprintf(log_msg,"%04X",offset_temp[T_SOCKET]);
		WRITELN(log_msg);
	}
	
@@END_MACRO 

@@PLAN OPA_test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = OPA_test;
	
	double verifyValue[MAX_SITE] = {0.0};

	char _C_opa_mode[11][32]={"FOLLOW_MODE","PGA_X2","PGA_X4","PGA_X8","PGA_X16","PGA_X32",
						 "DIFF_X2","DIFF_X4","DIFF_X8","DIFF_X16","DIFF_X32"};
	double _C_opa_inp0[11]={1.65,1.2,0.6,0.3,0.15,0.075,2,1.8,1.7,0.9,0.85};
	double _C_opa_inn0[11]={99,99,99,99,99,99,1.6,1.6,1.6,0.8,0.8};
	double _C_opa_down[11]={1.62,2.1,2.1,2.1,2.1,1.8,2.1,2.1,2.1,2.1,1.8};
	double _C_opa_up[11]={1.68,2.7,2.7,2.7,2.7,2.7,2.7,2.7,2.7,2.7,2.7};
	char _C_pat_st[48],_C_pat_sp[48],log_msg[48];
	
	CALL_MACRO POWER_ON(_C_VCC_TYP);
	
	RUN_PATTERN(PT104_OPA_GPIO_INIT:START,PT104_OPA_GPIO_INIT:END,1,TS_500K);	
	
	
	for(int it=0;it<11;it++)
	{
		sprintf(_C_pat_st,"PT104_OPA_%s_Test:START",_C_opa_mode[it]);
		sprintf(_C_pat_sp,"PT104_OPA_%s_Test:END",_C_opa_mode[it]);

		RUN_PATTERN(_C_pat_st,_C_pat_sp,1,TS_500K);

		LOGIC_PPMU_FV(OPA_INP0,_C_opa_inp0[it],E1,I2);

		if(_C_opa_inn0[it]<90) LOGIC_PPMU_FV(OPA_INN,_C_opa_inn0[it],E1,I2);
		
		WAIT(10MS);

		switch(it)
		{
			case 0:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_FOLLOW_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);

				C_ASSIGN(GB6,PC15);
				for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
				{
					OPA_OFFSET[T_SOCKET] = GB[5+T_SOCKET*64];
				}
				CALL_MACRO write_pat_opa(OPA_OFFSET);
				LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:opa1_w_p_st, fbist_page_prog_uid:opa1_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
				LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:opa1_r_p_st, fbist_page_read_uid:opa1_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);
				sprintf(log_msg,"%04X",GB[0+0*64]);
				WRITELN(log_msg);
				C_ASSIGN(GB6,PC14);
				for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
				{
					OPA_OFFSET[T_SOCKET] = GB[5+T_SOCKET*64];
				}
				CALL_MACRO write_pat_opa(OPA_OFFSET);
				LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:opa2_w_p_st, fbist_page_prog_uid:opa2_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
				LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:opa2_r_p_st, fbist_page_read_uid:opa2_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);
				sprintf(log_msg,"%04X",GB[0+0*64]);
				WRITELN(log_msg);
				C_ASSIGN(GB6,PB2);
				for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
				{
					OPA_OFFSET[T_SOCKET] = GB[5+T_SOCKET*64];
				}
				CALL_MACRO write_pat_opa(OPA_OFFSET);
				LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:opa3_w_p_st, fbist_page_prog_uid:opa3_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
				LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:opa3_r_p_st, fbist_page_read_uid:opa3_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);
				sprintf(log_msg,"%04X",GB[0+0*64]);
				WRITELN(log_msg);
				C_ASSIGN(GB6,PB10);
				for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
				{
					OPA_OFFSET[T_SOCKET] = GB[5+T_SOCKET*64];
				}
				CALL_MACRO write_pat_opa(OPA_OFFSET);
				LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:opa4_w_p_st, fbist_page_prog_uid:opa4_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
				LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:opa4_r_p_st, fbist_page_read_uid:opa4_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);
				sprintf(log_msg,"%04X",GB[0+0*64]);
				WRITELN(log_msg);

			break;
			case 1:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_PGA_X2_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			case 2:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_PGA_X4_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			case 3:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_PGA_X8_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			case 4:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_PGA_X16_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			case 5:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_PGA_X32_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			case 6:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_DIFF_X2_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			case 7:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_DIFF_X4_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			case 8:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_DIFF_X8_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			case 9:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_DIFF_X16_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			case 10:
				LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_opa_down[it], UP_LIMIT=_C_opa_up[it],LOG_ALIAS=OPA_DIFF_X32_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
			break;
			
		}
		

	}
	CALL_MACRO POWER_OFF();
	CONDITION
		IF_FAIL
		REJECT_BIN =25;
@@END_PLAN

@@PLAN OPA_test_1
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = OPA_test_1;
	
	double _C_FOLLOW_DOWN_LIMIT = 1.62;
	double _C_FOLLOW_UP_LIMIT = 1.68;
	
	double _C_PGA_X2_DOWN_LIMIT = 2.1;
	double _C_PGA_X2_UP_LIMIT = 2.7;	
	
	double _C_PGA_X4_DOWN_LIMIT = 2.1;
	double _C_PGA_X4_UP_LIMIT = 2.7;
	
	double _C_PGA_X8_DOWN_LIMIT = 2.1;
	double _C_PGA_X8_UP_LIMIT = 2.7;
	
	double _C_PGA_X16_DOWN_LIMIT = 2.1;
	double _C_PGA_X16_UP_LIMIT = 2.7;
	
	double _C_PGA_X32_DOWN_LIMIT = 1.8;
	double _C_PGA_X32_UP_LIMIT = 2.7;
	
	double _C_DIFF_X2_DOWN_LIMIT = 2.1;
	double _C_DIFF_X2_UP_LIMIT = 2.7;	
	
	double _C_DIFF_X4_DOWN_LIMIT = 2.1;
	double _C_DIFF_X4_UP_LIMIT = 2.7;	
	
	double _C_DIFF_X8_DOWN_LIMIT = 2.1;
	double _C_DIFF_X8_UP_LIMIT = 2.7;	
	
	double _C_DIFF_X16_DOWN_LIMIT = 2.1;
	double _C_DIFF_X16_UP_LIMIT = 2.7;	
	
	double _C_DIFF_X32_DOWN_LIMIT = 1.8;
	double _C_DIFF_X32_UP_LIMIT = 2.7;	

	///////////////////////////////OPA_FOLLOW_MODE//////////////////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_TYP);
	
	RUN_PATTERN(PT104_OPA_GPIO_INIT:START,PT104_OPA_GPIO_INIT:END,1,TS_500K);	
	RUN_PATTERN(PT104_OPA_FOLLOW_MODE_Test:START,PT104_OPA_FOLLOW_MODE_Test:END,1,TS_500K);

	LOGIC_PPMU_FV(OPA_INP0,1.65V,E1,I2);
	WAIT(5MS);
	
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_FOLLOW_DOWN_LIMIT, UP_LIMIT=_C_FOLLOW_UP_LIMIT,LOG_ALIAS=OPA_INP0_[PINGROUP],LOG_UNIT=V,MEAS_LOOP=20,MAVG);
	
	C_ASSIGN(GB6,PC15);
	
	int OPA1_OFFSET_W[MAX_SITE];
	
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
        OPA1_OFFSET_W[T_SOCKET]=fabs((int)((1.65-GB[5+T_SOCKET*64])*1000+0.5));
		OPA1_OFFSET_W[T_SOCKET]=((OPA1_OFFSET_W[T_SOCKET]/1000)%10)*4096+((OPA1_OFFSET_W[T_SOCKET]/100)%10)*256+((OPA1_OFFSET_W[T_SOCKET]/10)%10)*16+(OPA1_OFFSET_W[T_SOCKET]%10);

		if(GB[5+T_SOCKET*64]>1.65) OPA1_OFFSET_W[T_SOCKET]=(OPA1_OFFSET_W[T_SOCKET]&0x7FFF)|(1<<15);
		else OPA1_OFFSET_W[T_SOCKET]=(OPA1_OFFSET_W[T_SOCKET]&0x7FFF);
		
	}
	
	

	C_COMPARE(GB7, UNIT=NA, LOG_ALIAS=OPA1_OFFSET, LOG_UNIT=NA);
	

	
	/*
	LOGIC_PPMU_FV(OPA_INP1,1.65V,E1,I2);


	LOGIC_PPMU_FI(OPA_OUT1,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT1,DOWN_LIMIT=_C_FOLLOW_DOWN_LIMIT, UP_LIMIT=_C_FOLLOW_UP_LIMIT,LOG_ALIAS=OPA_INP1_[PINGROUP],LOG_UNIT=V);
	*/
	///////////////////////////////OPA_PGA_X2_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_PGA_X2_Test:START,PT104_OPA_PGA_X2_Test:END,1,TS_500K);

	LOGIC_PPMU_FV(OPA_INP0,1.2V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_PGA_X2_DOWN_LIMIT, UP_LIMIT=_C_PGA_X2_UP_LIMIT,LOG_ALIAS=OPA_INP0_X2_[PINGROUP],LOG_UNIT=V);
	/*	
	LOGIC_PPMU_FV(OPA_INP1,1.2V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT1,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT1,DOWN_LIMIT=_C_PGA_X2_DOWN_LIMIT, UP_LIMIT=_C_PGA_X2_UP_LIMIT,LOG_ALIAS=OPA_INP1_X2_[PINGROUP],LOG_UNIT=V);
	*/
	
	///////////////////////////////OPA_PGA_X4_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_PGA_X4_Test:START,PT104_OPA_PGA_X4_Test:END,1,TS_500K);

	LOGIC_PPMU_FV(OPA_INP0,0.6V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_PGA_X4_DOWN_LIMIT, UP_LIMIT=_C_PGA_X4_UP_LIMIT,LOG_ALIAS=OPA_INP0_X4_[PINGROUP],LOG_UNIT=V);
	/*
	LOGIC_PPMU_FV(OPA_INP1,0.6V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT1,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT1,DOWN_LIMIT=_C_PGA_X4_DOWN_LIMIT, UP_LIMIT=_C_PGA_X4_UP_LIMIT,LOG_ALIAS=OPA_INP1_X4_[PINGROUP],LOG_UNIT=V);
	*/
	
	///////////////////////////////OPA_PGA_X8_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_PGA_X8_Test:START,PT104_OPA_PGA_X8_Test:END,1,TS_500K);

	LOGIC_PPMU_FV(OPA_INP0,0.3V,E1,I2);


	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_PGA_X8_DOWN_LIMIT, UP_LIMIT=_C_PGA_X8_UP_LIMIT,LOG_ALIAS=OPA_INP0_X8_[PINGROUP],LOG_UNIT=V);
	/*
	LOGIC_PPMU_FV(OPA_INP1,0.3V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT1,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT1,DOWN_LIMIT=_C_PGA_X8_DOWN_LIMIT, UP_LIMIT=_C_PGA_X8_UP_LIMIT,LOG_ALIAS=OPA_INP1_X8_[PINGROUP],LOG_UNIT=V);
	*/
	///////////////////////////////OPA_PGA_X16_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_PGA_X16_Test:START,PT104_OPA_PGA_X16_Test:END,1,TS_500K);

	LOGIC_PPMU_FV(OPA_INP0,0.15V,E1,I2);


	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_PGA_X8_DOWN_LIMIT, UP_LIMIT=_C_PGA_X8_UP_LIMIT,LOG_ALIAS=OPA_INP0_X16_[PINGROUP],LOG_UNIT=V);
	/*
	LOGIC_PPMU_FV(OPA_INP1,0.15V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT1,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT1,DOWN_LIMIT=_C_PGA_X8_DOWN_LIMIT, UP_LIMIT=_C_PGA_X8_UP_LIMIT,LOG_ALIAS=OPA_INP1_X16_[PINGROUP],LOG_UNIT=V);
	*/
	///////////////////////////////OPA_PGA_X32_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_PGA_X32_Test:START,PT104_OPA_PGA_X32_Test:END,1,TS_500K);

	LOGIC_PPMU_FV(OPA_INP0,0.075V,E1,I2);


	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_PGA_X8_DOWN_LIMIT, UP_LIMIT=_C_PGA_X8_UP_LIMIT,LOG_ALIAS=OPA_INP0_X32_[PINGROUP],LOG_UNIT=V);
	/*
	LOGIC_PPMU_FV(OPA_INP1,0.075V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT1,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT1,DOWN_LIMIT=_C_PGA_X8_DOWN_LIMIT, UP_LIMIT=_C_PGA_X8_UP_LIMIT,LOG_ALIAS=OPA_INP1_X32_[PINGROUP],LOG_UNIT=V);
	*/
	///////////////////////////////OPA_DIFF_X2_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_DIFF_X2_Test:START,PT104_OPA_DIFF_X2_Test:END,1,TS_500K);
	
	LOGIC_PPMU_FV(OPA_INP0,2.0V,E1,I2);
	
	LOGIC_PPMU_FV(OPA_INN,1.6V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_DIFF_X2_DOWN_LIMIT, UP_LIMIT=_C_DIFF_X2_UP_LIMIT,LOG_ALIAS=OPA_DIFF_X2_[PINGROUP],LOG_UNIT=V);


	///////////////////////////////OPA_DIFF_X4_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_DIFF_X4_Test:START,PT104_OPA_DIFF_X4_Test:END,1,TS_500K);
	
	LOGIC_PPMU_FV(OPA_INP0,1.8V,E1,I2);
	
	LOGIC_PPMU_FV(OPA_INN,1.6V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_DIFF_X2_DOWN_LIMIT, UP_LIMIT=_C_DIFF_X2_UP_LIMIT,LOG_ALIAS=OPA_DIFF_X4_[PINGROUP],LOG_UNIT=V);

	///////////////////////////////OPA_DIFF_X8_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_DIFF_X8_Test:START,PT104_OPA_DIFF_X8_Test:END,1,TS_500K);
	
	LOGIC_PPMU_FV(OPA_INP0,1.7V,E1,I2);
	
	LOGIC_PPMU_FV(OPA_INN,1.6V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_DIFF_X2_DOWN_LIMIT, UP_LIMIT=_C_DIFF_X2_UP_LIMIT,LOG_ALIAS=OPA_DIFF_X8_[PINGROUP],LOG_UNIT=V);


	///////////////////////////////OPA_DIFF_X16_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_DIFF_X16_Test:START,PT104_OPA_DIFF_X16_Test:END,1,TS_500K);
	
	LOGIC_PPMU_FV(OPA_INP0,0.9V,E1,I2);
	
	LOGIC_PPMU_FV(OPA_INN,0.8V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_DIFF_X2_DOWN_LIMIT, UP_LIMIT=_C_DIFF_X2_UP_LIMIT,LOG_ALIAS=OPA_DIFF_X16_[PINGROUP],LOG_UNIT=V);

	///////////////////////////////OPA_DIFF_X32_MODE//////////////////////////////////////
	RUN_PATTERN(PT104_OPA_DIFF_X32_Test:START,PT104_OPA_DIFF_X32_Test:END,1,TS_500K);
	
	LOGIC_PPMU_FV(OPA_INP0,0.85V,E1,I2);
	
	LOGIC_PPMU_FV(OPA_INN,0.8V,E1,I2);

	LOGIC_PPMU_FI(OPA_OUT0,0UA, E1, I6);
	LOGIC_PPMU_MV(OPA_OUT0,DOWN_LIMIT=_C_DIFF_X2_DOWN_LIMIT, UP_LIMIT=_C_DIFF_X2_UP_LIMIT,LOG_ALIAS=OPA_DIFF_X32_[PINGROUP],LOG_UNIT=V);


	CALL_MACRO POWER_OFF();


	CONDITION
		IF_FAIL
		REJECT_BIN =49;
@@END_PLAN

@@PLAN DAC_test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = DAC_test;

	CALL_MACRO POWER_ON(_C_VCC_TYP); 
	
	RUN_PATTERN(PT104_DAC_GPIO_INIT:START,PT104_DAC_GPIO_INIT:END,1,TS_500K);
	LOGIC_PPMU_FI(PA4,-0.1UA, E2, I1);	
	LOGIC_PPMU_FI(PA7,-0.1UA, E2, I1);	
	LOGIC_PPMU_FI(PA5,-0.1UA, E2, I1);	
	WAIT(10MS);
	///////////////////////////VCC BUFFOFF DAC OUT1 PA4///////////////////////
	RUN_PATTERN(PT104_DAC_BUFFOFF_PA4_Test:START,PT104_DAC_BUFFOFF_PA4_Test:END,1,TS_500K);
	
	RUN_PATTERN(PT104_DAC_CODE_001:START,PT104_DAC_CODE_001:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.000V, UP_LIMIT=0.0108V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_001_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_002:START,PT104_DAC_CODE_002:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.000V, UP_LIMIT=0.0116V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_002_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_004:START,PT104_DAC_CODE_004:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.000V, UP_LIMIT=0.0132V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_004_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_008:START,PT104_DAC_CODE_008:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.000V, UP_LIMIT=0.0164V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_008_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_010:START,PT104_DAC_CODE_010:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.003V, UP_LIMIT=0.0229V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_010_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_020:START,PT104_DAC_CODE_020:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.016V, UP_LIMIT=0.0358V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_020_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_040:START,PT104_DAC_CODE_040:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.042V, UP_LIMIT=0.0616V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_040_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_080:START,PT104_DAC_CODE_080:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.093V, UP_LIMIT=0.1131V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_080_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_100:START,PT104_DAC_CODE_100:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.196V, UP_LIMIT=0.2163V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_100_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_200:START,PT104_DAC_CODE_200:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.403V, UP_LIMIT=0.4225V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_200_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_400:START,PT104_DAC_CODE_400:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.815V, UP_LIMIT=0.8350V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_400_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_800:START,PT104_DAC_CODE_800:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=1.640V, UP_LIMIT=1.6600V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_800_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_FFF:START,PT104_DAC_CODE_FFF:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=3.289V, UP_LIMIT=3.3092V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA4_FFF_Verify,LOG_UNIT=V);
	
	///////////////////////////VCC BUFFOFF DAC OUT1 PA5///////////////////////
	RUN_PATTERN(PT104_DAC_BUFFOFF_PA5_Test:START,PT104_DAC_BUFFOFF_PA5_Test:END,1,TS_500K);
	
	RUN_PATTERN(PT104_DAC_CODE_001:START,PT104_DAC_CODE_001:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.000V, UP_LIMIT=0.0108V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_001_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_002:START,PT104_DAC_CODE_002:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.000V, UP_LIMIT=0.0116V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_002_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_004:START,PT104_DAC_CODE_004:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.000V, UP_LIMIT=0.0132V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_004_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_008:START,PT104_DAC_CODE_008:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.000V, UP_LIMIT=0.0164V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_008_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_010:START,PT104_DAC_CODE_010:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.003V, UP_LIMIT=0.0229V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_010_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_020:START,PT104_DAC_CODE_020:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.016V, UP_LIMIT=0.0358V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_020_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_040:START,PT104_DAC_CODE_040:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.042V, UP_LIMIT=0.0616V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_040_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_080:START,PT104_DAC_CODE_080:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.093V, UP_LIMIT=0.1131V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_080_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_100:START,PT104_DAC_CODE_100:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.196V, UP_LIMIT=0.2163V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_100_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_200:START,PT104_DAC_CODE_200:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.403V, UP_LIMIT=0.4225V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_200_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_400:START,PT104_DAC_CODE_400:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.815V, UP_LIMIT=0.8350V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_400_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_800:START,PT104_DAC_CODE_800:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=1.640V, UP_LIMIT=1.6600V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_800_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_FFF:START,PT104_DAC_CODE_FFF:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=3.289V, UP_LIMIT=3.3092V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA5_FFF_Verify,LOG_UNIT=V);
	
	///////////////////////////VCC BUFFOFF DAC OUT1 PA7///////////////////////
	RUN_PATTERN(PT104_DAC_BUFFOFF_PA7_Test:START,PT104_DAC_BUFFOFF_PA7_Test:END,1,TS_500K);
	
	RUN_PATTERN(PT104_DAC_CODE_001:START,PT104_DAC_CODE_001:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.000V, UP_LIMIT=0.0108V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_001_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_002:START,PT104_DAC_CODE_002:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.000V, UP_LIMIT=0.0116V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_002_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_004:START,PT104_DAC_CODE_004:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.000V, UP_LIMIT=0.0132V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_004_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_008:START,PT104_DAC_CODE_008:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.000V, UP_LIMIT=0.0164V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_008_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_010:START,PT104_DAC_CODE_010:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.003V, UP_LIMIT=0.0229V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_010_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_020:START,PT104_DAC_CODE_020:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.016V, UP_LIMIT=0.0358V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_020_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_040:START,PT104_DAC_CODE_040:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.042V, UP_LIMIT=0.0616V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_040_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_080:START,PT104_DAC_CODE_080:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.093V, UP_LIMIT=0.1131V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_080_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_100:START,PT104_DAC_CODE_100:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.196V, UP_LIMIT=0.2163V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_100_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_200:START,PT104_DAC_CODE_200:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.403V, UP_LIMIT=0.4225V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_200_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_400:START,PT104_DAC_CODE_400:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.815V, UP_LIMIT=0.8350V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_400_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_800:START,PT104_DAC_CODE_800:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=1.640V, UP_LIMIT=1.6600V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_800_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_FFF:START,PT104_DAC_CODE_FFF:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=3.289V, UP_LIMIT=3.3092V,LOG_ALIAS=DAC_VCC_BUFFOFF_PA7_FFF_Verify,LOG_UNIT=V);
/*
	CALL_MACRO POWER_ON(_C_VCC_TYP); 
	
	RUN_PATTERN(PT104_DAC_GPIO_INIT:START,PT104_DAC_GPIO_INIT:END,1,TS_500K);
	LOGIC_PPMU_FI(PA4,-0.1UA, E2, I1);	
	LOGIC_PPMU_FI(PA7,-0.1UA, E2, I1);	
	LOGIC_PPMU_FI(PA5,-0.1UA, E2, I1);	
	WAIT(10MS);
	///////////////////////////VCC BUFFON DAC OUT1 PA4///////////////////////
	RUN_PATTERN(PT104_DAC_BUFFON_PA4_Test:START,PT104_DAC_BUFFON_PA4_Test:END,1,TS_500K);
	
	RUN_PATTERN(PT104_DAC_CODE_001:START,PT104_DAC_CODE_001:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.000V, UP_LIMIT=0.0108V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_001_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_002:START,PT104_DAC_CODE_002:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.000V, UP_LIMIT=0.0116V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_002_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_004:START,PT104_DAC_CODE_004:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.000V, UP_LIMIT=0.0132V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_004_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_008:START,PT104_DAC_CODE_008:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.000V, UP_LIMIT=0.0164V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_008_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_010:START,PT104_DAC_CODE_010:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.003V, UP_LIMIT=0.0229V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_010_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_020:START,PT104_DAC_CODE_020:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.016V, UP_LIMIT=0.0358V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_020_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_040:START,PT104_DAC_CODE_040:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.042V, UP_LIMIT=0.0616V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_040_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_080:START,PT104_DAC_CODE_080:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.093V, UP_LIMIT=0.1131V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_080_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_100:START,PT104_DAC_CODE_100:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.196V, UP_LIMIT=0.2163V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_100_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_200:START,PT104_DAC_CODE_200:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.403V, UP_LIMIT=0.4225V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_200_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_400:START,PT104_DAC_CODE_400:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.815V, UP_LIMIT=0.8350V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_400_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_800:START,PT104_DAC_CODE_800:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=1.640V, UP_LIMIT=1.6600V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_800_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_FFF:START,PT104_DAC_CODE_FFF:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=3.289V, UP_LIMIT=3.3092V,LOG_ALIAS=DAC_VCC_BUFFON_PA4_FFF_Verify,LOG_UNIT=V);
	
	///////////////////////////VCC BUFFON DAC OUT1 PA5///////////////////////
	RUN_PATTERN(PT104_DAC_BUFFON_PA5_Test:START,PT104_DAC_BUFFON_PA5_Test:END,1,TS_500K);
	
	RUN_PATTERN(PT104_DAC_CODE_001:START,PT104_DAC_CODE_001:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.000V, UP_LIMIT=0.0108V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_001_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_002:START,PT104_DAC_CODE_002:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.000V, UP_LIMIT=0.0116V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_002_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_004:START,PT104_DAC_CODE_004:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.000V, UP_LIMIT=0.0132V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_004_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_008:START,PT104_DAC_CODE_008:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.000V, UP_LIMIT=0.0164V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_008_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_010:START,PT104_DAC_CODE_010:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.003V, UP_LIMIT=0.0229V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_010_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_020:START,PT104_DAC_CODE_020:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.016V, UP_LIMIT=0.0358V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_020_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_040:START,PT104_DAC_CODE_040:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.042V, UP_LIMIT=0.0616V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_040_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_080:START,PT104_DAC_CODE_080:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.093V, UP_LIMIT=0.1131V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_080_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_100:START,PT104_DAC_CODE_100:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.196V, UP_LIMIT=0.2163V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_100_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_200:START,PT104_DAC_CODE_200:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.403V, UP_LIMIT=0.4225V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_200_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_400:START,PT104_DAC_CODE_400:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.815V, UP_LIMIT=0.8350V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_400_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_800:START,PT104_DAC_CODE_800:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=1.640V, UP_LIMIT=1.6600V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_800_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_FFF:START,PT104_DAC_CODE_FFF:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=3.289V, UP_LIMIT=3.3092V,LOG_ALIAS=DAC_VCC_BUFFON_PA5_FFF_Verify,LOG_UNIT=V);
	
	///////////////////////////VCC BUFFON DAC OUT1 PA7///////////////////////
	RUN_PATTERN(PT104_DAC_BUFFON_PA7_Test:START,PT104_DAC_BUFFON_PA7_Test:END,1,TS_500K);
	
	RUN_PATTERN(PT104_DAC_CODE_001:START,PT104_DAC_CODE_001:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.000V, UP_LIMIT=0.0108V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_001_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_002:START,PT104_DAC_CODE_002:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.000V, UP_LIMIT=0.0116V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_002_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_004:START,PT104_DAC_CODE_004:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.000V, UP_LIMIT=0.0132V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_004_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_008:START,PT104_DAC_CODE_008:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.000V, UP_LIMIT=0.0164V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_008_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_010:START,PT104_DAC_CODE_010:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.003V, UP_LIMIT=0.0229V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_010_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_020:START,PT104_DAC_CODE_020:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.016V, UP_LIMIT=0.0358V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_020_Verify,LOG_UNIT=V);

	RUN_PATTERN(PT104_DAC_CODE_040:START,PT104_DAC_CODE_040:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.042V, UP_LIMIT=0.0616V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_040_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_080:START,PT104_DAC_CODE_080:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.093V, UP_LIMIT=0.1131V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_080_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_100:START,PT104_DAC_CODE_100:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.196V, UP_LIMIT=0.2163V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_100_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_200:START,PT104_DAC_CODE_200:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.403V, UP_LIMIT=0.4225V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_200_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_400:START,PT104_DAC_CODE_400:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.815V, UP_LIMIT=0.8350V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_400_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_800:START,PT104_DAC_CODE_800:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=1.640V, UP_LIMIT=1.6600V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_800_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_FFF:START,PT104_DAC_CODE_FFF:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=3.289V, UP_LIMIT=3.3092V,LOG_ALIAS=DAC_VCC_BUFFON_PA7_FFF_Verify,LOG_UNIT=V);

	CALL_MACRO POWER_OFF();

	CALL_MACRO POWER_VREFBUF_ON(_C_VCC_TYP); 

	RUN_PATTERN(PT104_DAC_GPIO_INIT:START,PT104_DAC_GPIO_INIT:END,1,TS_500K);
	
	LOGIC_PPMU_FI(PA4,0UA, E1, I6);	
	LOGIC_PPMU_FI(PA5,0UA, E1, I6);
	WAIT(10MS);
	
	//////////////////////////VREF BUFFON DAC OUT PA4///////////////////////////////
	RUN_PATTERN(PT104_DAC_VREF_PA4_Test:START,PT104_DAC_VREF_PA4_Test:END,1,TS_500K);

	RUN_PATTERN(PT104_DAC_CODE_100:START,PT104_DAC_CODE_100:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.171V, UP_LIMIT=0.191V,LOG_ALIAS=DAC_VREF_BUFFON_PA4_100_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_200:START,PT104_DAC_CODE_200:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.353V, UP_LIMIT=0.373V,LOG_ALIAS=DAC_VREF_BUFFON_PA4_200_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_400:START,PT104_DAC_CODE_400:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=0.715V, UP_LIMIT=0.735V,LOG_ALIAS=DAC_VREF_BUFFON_PA4_400_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_800:START,PT104_DAC_CODE_800:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=1.440V, UP_LIMIT=1.460V,LOG_ALIAS=DAC_VREF_BUFFON_PA4_800_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_9C4:START,PT104_DAC_CODE_9C4:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=1.760V, UP_LIMIT=1.780V,LOG_ALIAS=DAC_VREF_BUFFON_PA4_9C4_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_C1C:START,PT104_DAC_CODE_C1C:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=2.185V, UP_LIMIT=2.205V,LOG_ALIAS=DAC_VREF_BUFFON_PA4_C1C_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_E92:START,PT104_DAC_CODE_E92:END,1,TS_500K);
	LOGIC_PPMU_MV(PA4,DOWN_LIMIT=2.631V, UP_LIMIT=2.651V,LOG_ALIAS=DAC_VREF_BUFFON_PA4_E92_Verify,LOG_UNIT=V);
	
	//////////////////////////VREF BUFFON DAC OUT PA5///////////////////////////////
	RUN_PATTERN(PT104_DAC_VREF_PA5_Test:START,PT104_DAC_VREF_PA5_Test:END,1,TS_500K);

	RUN_PATTERN(PT104_DAC_CODE_100:START,PT104_DAC_CODE_100:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.171V, UP_LIMIT=0.191V,LOG_ALIAS=DAC_VREF_BUFFON_PA5_100_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_200:START,PT104_DAC_CODE_200:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.353V, UP_LIMIT=0.373V,LOG_ALIAS=DAC_VREF_BUFFON_PA5_200_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_400:START,PT104_DAC_CODE_400:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=0.715V, UP_LIMIT=0.735V,LOG_ALIAS=DAC_VREF_BUFFON_PA5_400_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_800:START,PT104_DAC_CODE_800:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=1.440V, UP_LIMIT=1.460V,LOG_ALIAS=DAC_VREF_BUFFON_PA5_800_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_9C4:START,PT104_DAC_CODE_9C4:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=1.760V, UP_LIMIT=1.780V,LOG_ALIAS=DAC_VREF_BUFFON_PA5_9C4_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_C1C:START,PT104_DAC_CODE_C1C:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=2.185V, UP_LIMIT=2.205V,LOG_ALIAS=DAC_VREF_BUFFON_PA5_C1C_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_E92:START,PT104_DAC_CODE_E92:END,1,TS_500K);
	LOGIC_PPMU_MV(PA5,DOWN_LIMIT=2.631V, UP_LIMIT=2.651V,LOG_ALIAS=DAC_VREF_BUFFON_PA5_E92_Verify,LOG_UNIT=V);

	//////////////////////////VREF BUFFON DAC OUT PA7///////////////////////////////
	RUN_PATTERN(PT104_DAC_VREF_PA7_Test:START,PT104_DAC_VREF_PA7_Test:END,1,TS_500K);

	RUN_PATTERN(PT104_DAC_CODE_100:START,PT104_DAC_CODE_100:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.171V, UP_LIMIT=0.191V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_100_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_200:START,PT104_DAC_CODE_200:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.353V, UP_LIMIT=0.373V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_200_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_400:START,PT104_DAC_CODE_400:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.715V, UP_LIMIT=0.735V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_400_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_800:START,PT104_DAC_CODE_800:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=1.440V, UP_LIMIT=1.460V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_800_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_9C4:START,PT104_DAC_CODE_9C4:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=1.760V, UP_LIMIT=1.780V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_9C4_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_C1C:START,PT104_DAC_CODE_C1C:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=2.185V, UP_LIMIT=2.205V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_C1C_Verify,LOG_UNIT=V);
	
	RUN_PATTERN(PT104_DAC_CODE_E92:START,PT104_DAC_CODE_E92:END,1,TS_500K);
	LOGIC_PPMU_MV(PA7,DOWN_LIMIT=2.631V, UP_LIMIT=2.651V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_E92_Verify,LOG_UNIT=V);
*/

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =27; 
         
@@END_PLAN

@@PLAN DAC_Buffon_test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = DAC_Buffon_test;
	
	int dac_vref2p9_code_H[7] = {1,2,4,8,9,12,14};
	int dac_vref2p9_code_L[7] = {0,0,0,0,196,28,146};
	
	//int dac_vref2p9_code_H[7] = {7,7,7,8,8,8,8};
	//int dac_vref2p9_code_L[7] = {253,254,255,0,4,5,6};

	CALL_MACRO POWER_ON(_C_VCC_TYP); 
	
	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s023_st,Trigger_Num:s023_sp,1,VIH_5MHZ);

	LOGIC_PPMU_FI(PA7,-0.1UA, E1, I6);	
	LOGIC_PPMU_FI(PA0,-0.1UA, E1, I6);	


	WAIT(10MS);
	
	char _C_snd_st[100],_C_snd_sp[100];

	for(int item=0;item<7;item++)
	{
		RUN_PATTERN(Trigger_Num:s002_st,Trigger_Num:s002_sp,1,VIH_5MHZ);
		RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);
		RUN_PATTERN(Trigger_Num:s004_st,Trigger_Num:s004_sp,1,VIH_5MHZ);
		
		sprintf(_C_snd_st,"Trigger_Num:s%03d_st",dac_vref2p9_code_H[item]);
		sprintf(_C_snd_sp,"Trigger_Num:s%03d_sp",dac_vref2p9_code_H[item]);
		
		RUN_PATTERN(_C_snd_st,_C_snd_sp,1,VIH_5MHZ);
		
		sprintf(_C_snd_st,"Trigger_Num:s%03d_st",dac_vref2p9_code_L[item]);
		sprintf(_C_snd_sp,"Trigger_Num:s%03d_sp",dac_vref2p9_code_L[item]);
		
		RUN_PATTERN(_C_snd_st,_C_snd_sp,1,VIH_5MHZ);
		
		switch(item)
		{
			case 0:
				LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.171V, UP_LIMIT=0.191V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_100_Verify,LOG_UNIT=V);
				LOGIC_PPMU_MV(PA0,DOWN_LIMIT=0.171V, UP_LIMIT=0.191V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_100_Verify,LOG_UNIT=V);
			break;
			
			case 1:
				LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.353V, UP_LIMIT=0.373V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_200_Verify,LOG_UNIT=V);
			break;
			
			case 2:
				LOGIC_PPMU_MV(PA7,DOWN_LIMIT=0.715V, UP_LIMIT=0.735V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_400_Verify,LOG_UNIT=V);
			break;
			
			case 3:
				LOGIC_PPMU_MV(PA7,DOWN_LIMIT=1.440V, UP_LIMIT=1.460V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_800_Verify,LOG_UNIT=V);
			break;
			
			case 4:
				LOGIC_PPMU_MV(PA7,DOWN_LIMIT=1.760V, UP_LIMIT=1.780V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_9C4_Verify,LOG_UNIT=V);
			break;
			
			case 5:
				LOGIC_PPMU_MV(PA7,DOWN_LIMIT=2.185V, UP_LIMIT=2.205V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_C1C_Verify,LOG_UNIT=V);
			break;
			
			case 6:
				LOGIC_PPMU_MV(PA7,DOWN_LIMIT=2.631V, UP_LIMIT=2.651V,LOG_ALIAS=DAC_VREF_BUFFON_PA7_E92_Verify,LOG_UNIT=V);
			break;
		}
	}

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =27; 
         
@@END_PLAN


@@PLAN LSI_IWDG
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = LSI_IWDG;

	CALL_MACRO POWER_ON(_C_VCC_TYP);
	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s012_st,Trigger_Num:s012_sp,1,VIH_5MHZ);

	WAIT(100MS);
	
	LOGIC_PPMU_FI(PA13,0UA, E1, I6);
	LOGIC_PPMU_MV(PA13, UP_LIMIT=3.4V,DOWN_LIMIT=2.7V,LOG_ALIAS=LSI_IWDG_PA13,LOG_UNIT=V);
	
	LOGIC_PPMU_FI(PA11,0UA, E1, I6);
	LOGIC_PPMU_MV(PA11, UP_LIMIT=3.4V,DOWN_LIMIT=2.7V,LOG_ALIAS=LSI_IWDG_PA11,LOG_UNIT=V);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
		REJECT_BIN =49;
@@END_PLAN

@@PLAN ADC1_VCC_Test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = ADC1_VCC_Test;
 		 
	CALL_MACRO POWER_ON(_C_VCC_TYP); 		  
	///////////////////////////ADC1 External channel///////////////////  	
	LOGIC_SET_DRV_LEVEL(PD10 , 0.3V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC13 , 0.5V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC14 , 1.0V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC15 , 1.5V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PA0  , 2.0V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PA7  , 2.5V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC2  , 3.0V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC3  , 0.7V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PA1  , 1.2V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PA2  , 1.4V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PA5  , 1.8V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PA6  , 1.6V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PB0  , 2.3V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PB1  , 2.8V, 0.0V, 0.0V, VR1); 
	
	LOGIC_DRIVE_PIN(ADC1_PPMU_GROUP,DRIVE_ENABLE,HIGH);
	WAIT(5MS);

	RUN_PATTERN(PT104_ADC_TEST_INIT:START,PT104_ADC_TEST_INIT:END,1,TS_500K);  

	
	//LOGIC_SET_AC_DATALOG(PT104_ADC_CH_CAP:START,PT104_ADC_CH_CAP:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL);   
    //RUN_PATTERN(PT104_ADC_CH_CAP:START,PT104_ADC_CH_CAP:END,1,TS_500K);  
	//LOGIC_CLEAR_SET_AC_FLAG( );
	
	//LOGIC_READ_LOG(LOG_ARRAY, PA13,  352, 1,BIN,TRIG_PINNAME=TRIGPIN);//152byte
	//DAQ_ARRAY_TRANSFER(LOG_ARRAY,352,1, 8, "1", "1", UP_LIMIT=4096, DOWN_LIMIT=0,HEX);//152byte
	LOGIC_SET_AC_DATALOG(PT104_ADC_CH_CAP:START,PT104_ADC_CH_CAP:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL); 
	LOGIC_DAQ_TRANSFER_SETTING(PA13, "1", TRIG=PTN_TRIG,ACLOG_FILTER_BY_PTN_TRIG_MODE);
	RUN_PATTERN(PT104_ADC_CH_CAP:START,PT104_ADC_CH_CAP:END,1,TS_500K);          
	LOGIC_DAQ_DATA_READ(DATA_COUNT=352);
	
	int ADC_DATA[MAX_SITE][42] = {0};
	char log_msg[32];
	double temp = 0.0;
	
	for(int index=0;index<22;index++)
	{
		pin_check = checkPortBit(1,chanl_ADC1_num[index]);
		if(pin_check==1)
		{
			
			for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++) 
			{
				if(Sys_ActiveSite[T_SOCKET]==0)continue;
				ADC_DATA[T_SOCKET][index] = 0;
				for(int count=0;count<15;count++)
				{
					ADC_DATA[T_SOCKET][index] += (int)Sys_SW_BUFFER_DATA[T_SOCKET][count+(index*16)]<<count;
				}
				sprintf(_C_LOG_MSG_ADC1,"ADC1_MEAN_%s_Verify",chanl_ADC1_item[index]);
				WRITELN(_C_LOG_MSG_ADC1);
				GBX[1+1024*T_SOCKET] = ADC_DATA[T_SOCKET][index];
				temp = (ADC_DATA[T_SOCKET][index]/4096.0)*3.3;
				sprintf(log_msg,"S%d_ADC_CH%d = %0.3f",T_SOCKET,index,temp);
				WRITELN(log_msg);
			}
			if((index == 18) || (index == 20))continue;
			C_COMPARE(GBX2, DOWN_LIMIT=_C_ADC1_limit_down[index], UP_LIMIT=_C_ADC1_limit_up[index],LOG_ALIAS=_C_LOG_MSG_ADC1);
		}
	}

	LOGIC_DRIVE_PIN(ADC1_PPMU_GROUP,DRIVE_DISABLE);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =26; 
         
@@END_PLAN

@@PLAN ADC2_VCC_Test
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = ADC2_VCC_Test;
 		 
	CALL_MACRO POWER_ON(_C_VCC_TYP); 		  
	///////////////////////////ADC1 External channel///////////////////  	
	LOGIC_SET_DRV_LEVEL(PD10 , 0.3V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC13 , 0.5V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC14 , 1.0V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC15 , 1.5V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PB2  , 2.0V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PB10  , 2.5V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC0  , 3.0V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PC2  , 3.0V, 0.0V, 0.0V, VR1);	
	LOGIC_SET_DRV_LEVEL(PC1  , 0.7V, 0.0V, 0.0V, VR1); 
	LOGIC_SET_DRV_LEVEL(PA3  , 1.2V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PA1  , 1.2V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PD4  , 1.4V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PD5  , 1.8V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PA5  , 1.8V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PA4  , 1.6V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PC4  , 2.3V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PB0  , 2.3V, 0.0V, 0.0V, VR1);
	LOGIC_SET_DRV_LEVEL(PC5  , 2.8V, 0.0V, 0.0V, VR1); 
	
	LOGIC_DRIVE_PIN(ADC2_PPMU_GROUP,DRIVE_ENABLE,HIGH);
	WAIT(5MS);
	
	int ADC_DATA[MAX_SITE][42] = {0};
	char log_msg[32];
	double temp = 0.0;

	RUN_PATTERN(PT104_ADC2_TEST_INIT:START,PT104_ADC2_TEST_INIT:END,1,TS_500K);  

	
	LOGIC_SET_AC_DATALOG(PT104_ADC2_CH_CAP:START,PT104_ADC2_CH_CAP:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL); 
	LOGIC_DAQ_TRANSFER_SETTING(PA13, "1", TRIG=PTN_TRIG,ACLOG_FILTER_BY_PTN_TRIG_MODE);
	RUN_PATTERN(PT104_ADC2_CH_CAP:START,PT104_ADC2_CH_CAP:END,1,TS_500K);    
	LOGIC_CLEAR_SET_AC_FLAG( );  	
	LOGIC_DAQ_DATA_READ(DATA_COUNT=352);
	
	for(int index=0;index<22;index++)
	{
		pin_check = checkPortBit(1,chanl_ADC2_num[index]);
		if(pin_check==1)
		{
			
			for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++) 
			{
				if(Sys_ActiveSite[T_SOCKET]==0)continue;
				ADC_DATA[T_SOCKET][index] = 0;
				for(int count=0;count<15;count++)
				{
					ADC_DATA[T_SOCKET][index] += (int)Sys_SW_BUFFER_DATA[T_SOCKET][count+(index*16)]<<count;
				}
				sprintf(_C_LOG_MSG_ADC2,"ADC2_MEAN_%s_Verify",chanl_ADC2_item[index]);
				WRITELN(_C_LOG_MSG_ADC2);
				GBX[1+1024*T_SOCKET] = ADC_DATA[T_SOCKET][index];
				temp = (ADC_DATA[T_SOCKET][index]/4096.0)*3.3;
				sprintf(log_msg,"S%d_ADC_CH%d = %0.3f",T_SOCKET,index,temp);
				WRITELN(log_msg);
			}
			if((index == 18) || (index == 20) || (index == 21))continue;
			C_COMPARE(GBX2, DOWN_LIMIT=_C_ADC2_limit_down[index], UP_LIMIT=_C_ADC2_limit_up[index],LOG_ALIAS=_C_LOG_MSG_ADC2);
		}
	}

	LOGIC_DRIVE_PIN(ADC2_PPMU_GROUP,DRIVE_DISABLE);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL
			REJECT_BIN =26; 
         
@@END_PLAN

void bubbleSort(int arr[], int n) {
    int i, j, temp;
    for (i = 0; i < n - 1; i++) {
        for (j = 0; j < n - i - 1; j++) {
            if (arr[j] > arr[j + 1]) {
                temp = arr[j];
                arr[j] = arr[j + 1];
                arr[j + 1] = temp;
            }
        }
    }
} 


// PCD009_ADC_ADD_V01_00_PLANS_BEGIN
@@PLAN ADC_DUAL_VCC_Test
    SITE_SEQUENCE = OFF;
    DISABLE_BY_MARK_NO = NULL;
    S_SETUP_FILE = c:\set.dat;
    REMARK = ADC_DUAL_VCC_Test;
    CALL_MACRO POWER_ON(_C_VCC_TYP);
    // 沿用原FT供电：VCC、VCCA均为_C_VCC_TYP；不改变原POWER_ON宏。
    // INIT复位并停核，8MHz完成校准后切换ADC64MHz，不下载集合固件。
    RUN_PATTERN(PT104_FT_ADC_INIT:START,PT104_FT_ADC_INIT:END,1,TS_500K);
    RUN_PATTERN(PT104_FT_DUAL_CFG:START,PT104_FT_DUAL_CFG:END,1,TS_500K);
    LOGIC_SET_DRV_LEVEL(PD10,0.300V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PC13,0.500V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PC14,1.000V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PC15,1.500V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PA0,2.000V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PA7,2.500V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PC2,3.000V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PC3,0.700V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PA1,1.200V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PA2,1.400V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PA5,1.800V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PA6,1.600V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PB0,2.300V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PB1,2.800V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PB2,2.000V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PB10,2.500V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PC0,3.000V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PC1,0.700V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PA3,1.200V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PD4,1.400V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PD5,1.800V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PA4,1.600V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PC4,2.300V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PC5,2.800V,0.0V,0.0V,VR1);
    LOGIC_DRIVE_PIN(ADC_DUAL_SWDP_GROUP,DRIVE_ENABLE,HIGH);
    WAIT(5MS);
    // 连续采集窗口只设置一次，再由PTN_TRIG过滤数据拍。
    LOGIC_SET_AC_DATALOG(PT104_FT_DUAL_CAP:CAP_00,PT104_FT_DUAL_CAP:CAP_13_END,LOG_ENABLE_ALL,AC_IGNORE_FAIL);
    LOGIC_DAQ_TRANSFER_SETTING(PA13,"1",TRIG=PTN_TRIG,ACLOG_FILTER_BY_PTN_TRIG_MODE);
    RUN_PATTERN(PT104_FT_DUAL_CAP:START,PT104_FT_DUAL_CAP:END,1,TS_500K);
    LOGIC_DAQ_DATA_READ(DATA_COUNT=448);
    int adc_dual_data[MAX_SITE][2][14]={0};
    // 第i对先ADC1 CHi、后ADC2 CH(13-i)，每字16bit且低位先采。
    for(int pair=0;pair<14;pair++)
    {
        for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
        {
            if(Sys_ActiveSite[T_SOCKET]==0)continue;
            int raw1=0,raw2=0,valid1=1,valid2=1;
            for(int bit=0;bit<16;bit++)
            {
                int b1=(int)Sys_SW_BUFFER_DATA[T_SOCKET][pair*32+bit];
                int b2=(int)Sys_SW_BUFFER_DATA[T_SOCKET][pair*32+16+bit];
                if(b1!=0 && b1!=1)valid1=0;
                if(b2!=0 && b2!=1)valid2=0;
                raw1 |= (b1&1)<<bit;
                raw2 |= (b2&1)<<bit;
            }
            // 无效数据或高位异常送-1判FAIL，不先截成12bit掩盖异常。
            adc_dual_data[T_SOCKET][0][pair]=(valid1 && raw1<=4095)?raw1:-1;
            adc_dual_data[T_SOCKET][1][13-pair]=(valid2 && raw2<=4095)?raw2:-1;
        }
    }
    for(int ch=0;ch<14;ch++)
    {
        if(checkPortBit(1,_C_ADC_DUAL_A1_pin_num[ch])==1)
        {
            sprintf(_C_LOG_MSG_ADC_DUAL_ADD,"ADC_DUAL_A1_CH%d_%s_Verify",ch,_C_ADC_DUAL_A1_pin[ch]);
            for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
            {
                if(Sys_ActiveSite[T_SOCKET]==0)continue;
                GBX[1+1024*T_SOCKET]=adc_dual_data[T_SOCKET][0][ch];
            }
            C_COMPARE(GBX2,DOWN_LIMIT=_C_ADC_DUAL_A1_low[ch],UP_LIMIT=_C_ADC_DUAL_A1_high[ch],LOG_ALIAS=_C_LOG_MSG_ADC_DUAL_ADD);
        }
        if(checkPortBit(1,_C_ADC_DUAL_A2_pin_num[ch])==1)
        {
            sprintf(_C_LOG_MSG_ADC_DUAL_ADD,"ADC_DUAL_A2_CH%d_%s_Verify",ch,_C_ADC_DUAL_A2_pin[ch]);
            for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
            {
                if(Sys_ActiveSite[T_SOCKET]==0)continue;
                GBX[1+1024*T_SOCKET]=adc_dual_data[T_SOCKET][1][ch];
            }
            C_COMPARE(GBX2,DOWN_LIMIT=_C_ADC_DUAL_A2_low[ch],UP_LIMIT=_C_ADC_DUAL_A2_high[ch],LOG_ALIAS=_C_LOG_MSG_ADC_DUAL_ADD);
        }
    }
    LOGIC_DRIVE_PIN(ADC_DUAL_SWDP_GROUP,DRIVE_DISABLE);
    CALL_MACRO POWER_OFF();
    CONDITION
        IF_FAIL
            REJECT_BIN =26;
@@END_PLAN

@@PLAN ADC_DIFF_VCC_Test
    SITE_SEQUENCE = OFF;
    DISABLE_BY_MARK_NO = NULL;
    S_SETUP_FILE = c:\set.dat;
    REMARK = ADC_DIFF_VCC_Test;
    CALL_MACRO POWER_ON(_C_VCC_TYP);
    // 差分选路采用未验证旧参考的SQR/DIFSEL，首次须保留原始码验证。
    RUN_PATTERN(PT104_FT_ADC_INIT:START,PT104_FT_ADC_INIT:END,1,TS_500K);
    RUN_PATTERN(PT104_FT_DIFF_CFG:START,PT104_FT_DIFF_CFG:END,1,TS_500K);
    LOGIC_SET_DRV_LEVEL(PC3,1.650V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PA1,1.650V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PD4,2.300V,0.0V,0.0V,VR1);
    LOGIC_SET_DRV_LEVEL(PD5,1.000V,0.0V,0.0V,VR1);
    LOGIC_DRIVE_PIN(DIFF_ADC_PPMU_GROUP,DRIVE_ENABLE,HIGH);
    WAIT(5MS);
    // 连续采集窗口只设置一次，再由PTN_TRIG过滤数据拍。
    LOGIC_SET_AC_DATALOG(PT104_FT_DIFF_CAP:CAP_00,PT104_FT_DIFF_CAP:CAP_01_END,LOG_ENABLE_ALL,AC_IGNORE_FAIL);
    LOGIC_DAQ_TRANSFER_SETTING(PA13,"1",TRIG=PTN_TRIG,ACLOG_FILTER_BY_PTN_TRIG_MODE);
    RUN_PATTERN(PT104_FT_DIFF_CAP:START,PT104_FT_DIFF_CAP:END,1,TS_500K);
    LOGIC_DAQ_DATA_READ(DATA_COUNT=32);
    int adc_diff_data[MAX_SITE][2]={0};
    int adc_diff_present[2]={checkPortBit(2,0x33,0x11),checkPortBit(2,0x44,0x45)};
    for(int adc=0;adc<2;adc++)
    {
        if(adc_diff_present[adc]==0)
        {
            WRITELN("ADC_DIFF pair not bonded: skipped, no result judged");
            continue;
        }
        if(adc==0)sprintf(_C_LOG_MSG_ADC_DIFF_ADD,"ADC_DIFF_A1_PC3_PA1_Verify");
        else sprintf(_C_LOG_MSG_ADC_DIFF_ADD,"ADC_DIFF_A2_PD4_PD5_Verify");
        for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
        {
            if(Sys_ActiveSite[T_SOCKET]==0)continue;
            int raw=0,valid=1;
            for(int bit=0;bit<16;bit++)
            {
                int value=(int)Sys_SW_BUFFER_DATA[T_SOCKET][adc*16+bit];
                if(value!=0 && value!=1)valid=0;
                raw |= (value&1)<<bit;
            }
            adc_diff_data[T_SOCKET][adc]=(valid && raw<=4095)?raw:-1;
            GBX[1+1024*T_SOCKET]=adc_diff_data[T_SOCKET][adc];
        }
        C_COMPARE(GBX2,DOWN_LIMIT=_C_ADC_DIFF_low[adc],UP_LIMIT=_C_ADC_DIFF_high[adc],LOG_ALIAS=_C_LOG_MSG_ADC_DIFF_ADD);
    }
    LOGIC_DRIVE_PIN(DIFF_ADC_PPMU_GROUP,DRIVE_DISABLE);
    CALL_MACRO POWER_OFF();
    CONDITION
        IF_FAIL
            REJECT_BIN =26;
@@END_PLAN
// PCD009_ADC_ADD_V01_00_PLANS_END

@@PLAN ADC_AWG
	SITE_SEQUENCE      = OFF;	
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	
	int Adc_data[MAX_SITE][4096];
	int AdcX4_data[MAX_SITE][4096];
	double Inl_code[MAX_SITE][4096];
	double Dnl_code[MAX_SITE][4096];
	double Inl_min_code[MAX_SITE];
	double Inl_max_code[MAX_SITE]; 
	double Inl_abs_max_code[MAX_SITE];
	double Dnl_min_code[MAX_SITE];
	double Dnl_max_code[MAX_SITE]; 
	double Dnl_abs_max_code[MAX_SITE];
	double Offset_err[MAX_SITE];
	double Gain_err[MAX_SITE];
	int bubble_arry[4] = {0};
	char buffer[1000]; 
	int p=100;
	int r=0;
	int i=0;
	int  k; 	     
	int  j;
	int  n;
	int main_adc[MAX_SITE][4096]={0},main_adc1[MAX_SITE][4096]={0},nn=0;
	
	CALL_MACRO POWER_ON(_C_VCC_TYP);
	
	MIX_CLOSE_VRS_OUTPUT_RELAY(BUFFER_pos,ON,WAIT=0.5MS);
	MIX_FORCE_VRS(BUFFER_pos, 7V);	
	
	IO_CLOSE_USER_RELAY("UR_AWG1",CONNECT_MODE,WAIT=1MS);
	

	RUN_PATTERN(PT104_ADC_TEST_INIT:START,PT104_ADC_TEST_INIT:END,1,TS_500K);
	
	char log_msg[256];

	LOGIC_SET_BP_TRIG_SOURCE(1,CH_DRV,AWGT);

	MIX_HR_AWG_PATH_SET(ADC12_AWG,FILTER=20KHZ_LOW_PASS,GAIN=1,OUTPUT=SINGLE_END,OFFSET_V=1.65,CH_RLY_ON,WAIT=0.5MS);
	MIX_HR_AWG_START_SYNTHESIZE(ADC12_AWG,RAMP_3P3:START,RAMP_3P3:END,TRIG_SEL=BP_TRIG1,TRIG_TYPE=HIGH_ACTIVE);

	LOGIC_DAQ_TRANSFER_SETTING(PA13, "1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16", TRIG=PTN_TRIG,TRIG_DELAY=60NS);
	//special_mark
	if(strcmp(Sys_PJ_NAME,"L_PY32F420AC2CT7_25C_V00_50_8SS100_FT.PJ")==0)
	{
		RUN_PATTERN(PT104_ADC1_PB1_AWG_CAP:START,PT104_ADC1_PB1_AWG_CAP:END,1,TS_5MHZ,IGNORE_FAIL);
	}
	else if(strcmp(Sys_PJ_NAME,"Y_PY32F420AR1BTH_25C_V00_50_8SS100_FT.PJ")==0)
	{
		RUN_PATTERN(PT104_ADC1_PB0_AWG_CAP:START,PT104_ADC1_PB0_AWG_CAP:END,1,TS_5MHZ,IGNORE_FAIL);
	}
	else if(strcmp(Sys_PJ_NAME,"L_PY32F420AC1CT7_25C_V00_50_8SS100_FT.PJ")==0)
	{
		RUN_PATTERN(PT104_ADC1_PA6_AWG_CAP:START,PT104_ADC1_PA6_AWG_CAP:END,1,TS_5MHZ,IGNORE_FAIL);
	}
	    

	LOGIC_DAQ_DATA_READ(DATA_COUNT=16384,FAST_MODE);

	MIX_HR_AWG_STOP_SYNTHESIZE(ADC12_AWG);
	
	IO_CLOSE_USER_RELAY(NULL,WAIT=1MS);


   for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                       
   {                                                                                                     
		if(Sys_ActiveSite[T_SOCKET]==0)continue;  
		for(j=0;j<16384;j++)//j=total_byte
		{
			AdcX4_data[T_SOCKET][j]=0;
			AdcX4_data[T_SOCKET][j] = (int)Sys_SW_BUFFER_DATA[T_SOCKET][j]; 
			//sprintf(buffer,"ADC_CODE_%d=%d",j,Adc_data[T_SOCKET][j]);
			//WRITELN(buffer);
		}
		for(i=0;i<4096;i++)
		{                
			Adc_data[T_SOCKET][i]=0;  
			bubble_arry[0] = AdcX4_data[T_SOCKET][i*4+0];
			bubble_arry[1] = AdcX4_data[T_SOCKET][i*4+1];
			bubble_arry[2] = AdcX4_data[T_SOCKET][i*4+2];
			bubble_arry[3] = AdcX4_data[T_SOCKET][i*4+3];

			bubbleSort(bubble_arry,4); 
			
			Adc_data[T_SOCKET][i] = (bubble_arry[1]+bubble_arry[2])/2;   
			//sprintf(buffer, "main_adc0_%02d=%02d",i,Adc_data[T_SOCKET][i]);  
			//WRITELN(buffer);                                                                       
		}          

	}  

	
	double RawDate[MAX_SITE][4096];
	PRINT_TEXT("DNL/INL/offerr/gain");
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                       
	{                                                                                                     
		if(Sys_ActiveSite[T_SOCKET]==0)continue; 	

		for(j=0;j<4096;j++)//j=total_byte
		{
			RawDate[T_SOCKET][j] = Adc_data[T_SOCKET][j]; 
		}
	}  

	double INL_max[MAX_SITE],INL_min[MAX_SITE],DNL_max[MAX_SITE],DNL_min[MAX_SITE];  
	for(int site=0;site<Sys_TEST_DIE;site++)
	{
		if(Sys_ActiveSite[site]==0)continue;  
		DNL_max[site]=-1000;
		INL_max[site]=-1000;
		DNL_min[site]=1000;
		INL_min[site]=1000;
	}      

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                       
	{                                                                                                     
		if(Sys_ActiveSite[T_SOCKET]==0)continue; 	
		for(int i=0;i<4096;i++)
		{
			Dnl_code[T_SOCKET][i]=0;
			Inl_code[T_SOCKET][i]=0;
		}   
	}

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                       
	{                                                                                                     
		if(Sys_ActiveSite[T_SOCKET]==0)continue; 	

		Inl_code[T_SOCKET][0]=RawDate[T_SOCKET][0]-0;     	   
		////////////////////////////////////////    
		for(int i=1;i<4096;i++)
		{
			Dnl_code[T_SOCKET][i]=(RawDate[T_SOCKET][i]-RawDate[T_SOCKET][i-1])-1;
		}   
	}  

	double Liner[4094];
	double CodeN[4094];
	double a0[MAX_SITE],b0[MAX_SITE];

	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)                                                       
	{                                                                                                     
		if(Sys_ActiveSite[T_SOCKET]==0)continue; 	

		Dnl_code[T_SOCKET][0]=0;		   
		for(int i=1;i<4095;i++)
		{
			Liner[i-1]=RawDate[T_SOCKET][i];//Dnl_code[T_SOCKET][i]+Dnl_code[T_SOCKET][i-1]+i;
			CodeN[i-1]=i;
		}  
		double aaa=0;
		double bbb=0;
		Polyfit(CodeN,Liner,4094,&bbb,&aaa);

		b0[T_SOCKET]=bbb;
		a0[T_SOCKET]=aaa;
		sprintf(buffer, "a=%f  b=%f",a0[T_SOCKET],b0[T_SOCKET]);  WRITELN(buffer);

		Offset_err[T_SOCKET]  =b0[T_SOCKET];
		Gain_err[T_SOCKET]    =(a0[T_SOCKET]-1)*4096;



		double temp[4094]; 
		for(int i=1;i<4095;i++)
		{
			temp[i-1]=Dnl_code[T_SOCKET][i]+Dnl_code[T_SOCKET][i-1];
		}

		Polyfit(CodeN,temp,4094,&bbb,&aaa);

		b0[T_SOCKET]=bbb;
		a0[T_SOCKET]=aaa;

		Inl_code[T_SOCKET][0]=0;
		for(int i=1;i<4096;i++)
		{
			Inl_code[T_SOCKET][i]=temp[i-1] - ( a0[T_SOCKET]*i+b0[T_SOCKET] );
		}

		for(int i=1;i<=4095;i++)
		{
			if(Dnl_code[T_SOCKET][i]>DNL_max[T_SOCKET])
			{
				DNL_max[T_SOCKET]=Dnl_code[T_SOCKET][i];
			}
			if(Dnl_code[T_SOCKET][i]<DNL_min[T_SOCKET])
			{
				DNL_min[T_SOCKET]=Dnl_code[T_SOCKET][i];
			}
		}
		for(int i=1;i<=4095;i++)
		{
			if(Inl_code[T_SOCKET][i]>INL_max[T_SOCKET])
			{
				INL_max[T_SOCKET]=Inl_code[T_SOCKET][i];
			}
			if(Inl_code[T_SOCKET][i]<INL_min[T_SOCKET])
			{
				INL_min[T_SOCKET]=Inl_code[T_SOCKET][i];
			}
		}


		Dnl_min_code[T_SOCKET]=DNL_min[T_SOCKET];//Dnl_code[T_SOCKET][0];  
		Dnl_max_code[T_SOCKET]=DNL_max[T_SOCKET];///Dnl_code[T_SOCKET][4095];  
		Inl_min_code[T_SOCKET]=INL_min[T_SOCKET];//Inl_code[T_SOCKET][0];  
		Inl_max_code[T_SOCKET]=INL_max[T_SOCKET];//Inl_code[T_SOCKET][4095];  

		GBX[1+1024*T_SOCKET] = Offset_err[T_SOCKET];	
		GBX[2+1024*T_SOCKET] = Gain_err[T_SOCKET];	
		GBX[3+1024*T_SOCKET] = Dnl_min_code[T_SOCKET];	
		GBX[4+1024*T_SOCKET] = Dnl_max_code[T_SOCKET];	
		GBX[5+1024*T_SOCKET] = Inl_min_code[T_SOCKET];	
		GBX[6+1024*T_SOCKET] = Inl_max_code[T_SOCKET];	

	}        
	C_COMPARE(GBX2, UP_LIMIT=180,   DOWN_LIMIT=-180,LOG_ALIAS=AWG_14BIT_1_Offset_err);
	C_COMPARE(GBX3, UP_LIMIT=180,   DOWN_LIMIT=-180,LOG_ALIAS=AWG_14BIT_1_Gain_err);
	C_COMPARE(GBX4, UP_LIMIT=180,   DOWN_LIMIT=-180,LOG_ALIAS=AWG_14BIT_1_Dnl_min_code);
	C_COMPARE(GBX5, UP_LIMIT=180,   DOWN_LIMIT=-180,LOG_ALIAS=AWG_14BIT_1_Dnl_max_code);
	C_COMPARE(GBX6, UP_LIMIT=180,   DOWN_LIMIT=-180,LOG_ALIAS=AWG_14BIT_1_Inl_min_code);
	C_COMPARE(GBX7, UP_LIMIT=180,   DOWN_LIMIT=-180,LOG_ALIAS=AWG_14BIT_1_Inl_max_code);
 

	CONDITION
		IF_FAIL
			REJECT_BIN =43; 
            
@@END_PLAN


@@PLAN COMP_Test
    SITE_SEQUENCE = OFF;
    DISABLE_BY_MARK_NO = NULL;
    S_SETUP_FILE = c:\set.dat;
    REMARK = COMP_Test;

    // 沿用原checkPortBit；PINA_MAX等应已由原流程按封装设置。
    // 公共SWD脚PA13/PA14或输出PD1缺失时，按设置未就绪处理，不运行本项。
    if(_C_COMP_VOLTAGES_EDITED==0 || _C_COMP_TIMING_READY==0 || checkPortBit(3,0x1D,0x1E,0x41)==0)
    {
        for(int site=0;site<Sys_TEST_DIE;site++)
        {
            if(Sys_ActiveSite[site])GBX[1+1024*site]=1;
        }
        C_COMPARE(GBX2,DOWN_LIMIT=0,UP_LIMIT=0,LOG_ALIAS="COMP_SETTING_NOT_READY");
    }
    else
    {
        CALL_MACRO POWER_ON(_C_VCC_TYP);
        LOGIC_DISCONNECT_PPMU_PIN(COMP_ALL_USED);
        LOGIC_CLOSE_PE_RELAY(IO_ALLPINS,WAIT=3MS);
        LOGIC_DRIVE_PIN(COMP_ALL_USED,DRIVE_DISABLE,LOW,ALL_SITE_ON);
        LOGIC_SET_DRIVE_MODE_PIN(COMP_ALL_USED,NORMAL,ALL_SITE_ON);
        LOGIC_SET_CMP_LEVEL(PD1,_C_COMP_VOH,_C_COMP_VOL,VR1);
        LOGIC_SET_CMP_LEVEL(PA7,_C_COMP_VOH,_C_COMP_VOL,VR1);
        LOGIC_SET_CMP_LEVEL(PB2,_C_COMP_VOH,_C_COMP_VOL,VR1);
        RUN_PATTERN(PT104_FT_COMP_INIT:START,PT104_FT_COMP_INIT:END,1,TS_500K);



        char _C_comp_st[96],_C_comp_sp[96];
        char _C_comp_p[16],_C_comp_n[16];

        //////////////////// 功能、小压差：20个组合循环 ////////////////////
        // case只配置通道和电压，等待与FUNC调用统一写在switch后。
        for(int item=1;item<=20;item++)
        {
            LOGIC_DRIVE_PIN(COMP_STIM_PINS,DRIVE_DISABLE);
            switch(item)
            {
            case 1: // COMP1 PC2(+) / PC3(-)
                pin_check=checkPortBit(3,0x32,0x33,0x41); // PC2,PC3,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP1_PC2_PC3:START,PT104_FT_COMP1_PC2_PC3:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PC3,0.500V,0.500V,0.0V,VR1);
                LOGIC_DRIVE_PIN(PC3,DRIVE_ENABLE,HIGH);
                LOGIC_SET_DRV_LEVEL(PC2,0.550V,0.450V,0.0V,VR1);
                break;
            case 2: // COMP1 PC1(+) / DAC1(-)
                pin_check=checkPortBit(2,0x31,0x41); // PC1,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP1_PC1_DAC1:START,PT104_FT_COMP1_PC1_DAC1:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PC1,0.875V,0.775V,0.0V,VR1);
                break;
            case 3: // COMP1 PC0(+) / DAC2(-)
                pin_check=checkPortBit(2,0x30,0x41); // PC0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP1_PC0_DAC2:START,PT104_FT_COMP1_PC0_DAC2:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PC0,0.875V,0.775V,0.0V,VR1);
                break;
            case 4: // COMP1 OPA1(+) / PA0(-)
                pin_check=checkPortBit(3,0x32,0x10,0x41); // PC2,PA0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP1_OPA1_PA0:START,PT104_FT_COMP1_OPA1_PA0:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA0,1.500V,1.500V,0.0V,VR1);
                LOGIC_DRIVE_PIN(PA0,DRIVE_ENABLE,HIGH);
                LOGIC_SET_DRV_LEVEL(PC2,1.550V,1.450V,0.0V,VR1);
                break;
            case 5: // COMP1 TS(+) / PA0(-)
                pin_check=checkPortBit(2,0x10,0x41); // PA0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP1_TS_PA0:START,PT104_FT_COMP1_TS_PA0:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA0,1.077V,0.700V,0.0V,VR1);
                break;
            case 6: // COMP2 PA1(+) / PA2(-)
                pin_check=checkPortBit(3,0x11,0x12,0x41); // PA1,PA2,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP2_PA1_PA2:START,PT104_FT_COMP2_PA1_PA2:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA2,1.500V,1.500V,0.0V,VR1);
                LOGIC_DRIVE_PIN(PA2,DRIVE_ENABLE,HIGH);
                LOGIC_SET_DRV_LEVEL(PA1,1.550V,1.450V,0.0V,VR1);
                break;
            case 7: // COMP2 OPA1(+) / DAC1(-)
                pin_check=checkPortBit(2,0x32,0x41); // PC2,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP2_OPA1_DAC1:START,PT104_FT_COMP2_OPA1_DAC1:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PC2,0.875V,0.775V,0.0V,VR1);
                break;
            case 8: // COMP2 OPA2(+) / DAC2(-)
                pin_check=checkPortBit(2,0x11,0x41); // PA1,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP2_OPA2_DAC2:START,PT104_FT_COMP2_OPA2_DAC2:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA1,0.875V,0.775V,0.0V,VR1);
                break;
            case 9: // COMP2 COMP1_INP2(+) / PA0(-)
                pin_check=checkPortBit(3,0x30,0x10,0x41); // PC0,PA0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP2_COMP1_INP2_PA0:START,PT104_FT_COMP2_COMP1_INP2_PA0:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA0,1.500V,1.500V,0.0V,VR1);
                LOGIC_DRIVE_PIN(PA0,DRIVE_ENABLE,HIGH);
                LOGIC_SET_DRV_LEVEL(PC0,1.550V,1.450V,0.0V,VR1);
                break;
            case 10: // COMP2 TS(+) / PA0(-)
                pin_check=checkPortBit(2,0x10,0x41); // PA0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP2_TS_PA0:START,PT104_FT_COMP2_TS_PA0:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA0,1.077V,0.700V,0.0V,VR1);
                break;
            case 11: // COMP3 PA5(+) / PA6(-)
                pin_check=checkPortBit(3,0x15,0x16,0x41); // PA5,PA6,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP3_PA5_PA6:START,PT104_FT_COMP3_PA5_PA6:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA6,0.500V,0.500V,0.0V,VR1);
                LOGIC_DRIVE_PIN(PA6,DRIVE_ENABLE,HIGH);
                LOGIC_SET_DRV_LEVEL(PA5,0.550V,0.450V,0.0V,VR1);
                break;
            case 12: // COMP3 PA4(+) / DAC1(-)
                pin_check=checkPortBit(2,0x14,0x41); // PA4,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP3_PA4_DAC1:START,PT104_FT_COMP3_PA4_DAC1:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA4,0.875V,0.775V,0.0V,VR1);
                break;
            case 13: // COMP3 PD5(+) / DAC2(-)
                pin_check=checkPortBit(2,0x45,0x41); // PD5,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP3_PD5_DAC2:START,PT104_FT_COMP3_PD5_DAC2:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PD5,0.875V,0.775V,0.0V,VR1);
                break;
            case 14: // COMP3 OPA3(+) / PA0(-)
                pin_check=checkPortBit(3,0x15,0x10,0x41); // PA5,PA0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP3_OPA3_PA0:START,PT104_FT_COMP3_OPA3_PA0:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA0,1.500V,1.500V,0.0V,VR1);
                LOGIC_DRIVE_PIN(PA0,DRIVE_ENABLE,HIGH);
                LOGIC_SET_DRV_LEVEL(PA5,1.550V,1.450V,0.0V,VR1);
                break;
            case 15: // COMP3 TS(+) / PA0(-)
                pin_check=checkPortBit(2,0x10,0x41); // PA0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP3_TS_PA0:START,PT104_FT_COMP3_TS_PA0:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA0,1.077V,0.700V,0.0V,VR1);
                break;
            case 16: // COMP4 PC4(+) / PC5(-)
                pin_check=checkPortBit(3,0x34,0x35,0x41); // PC4,PC5,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP4_PC4_PC5:START,PT104_FT_COMP4_PC4_PC5:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PC5,1.500V,1.500V,0.0V,VR1);
                LOGIC_DRIVE_PIN(PC5,DRIVE_ENABLE,HIGH);
                LOGIC_SET_DRV_LEVEL(PC4,1.550V,1.450V,0.0V,VR1);
                break;
            case 17: // COMP4 OPA3(+) / DAC1(-)
                pin_check=checkPortBit(2,0x15,0x41); // PA5,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP4_OPA3_DAC1:START,PT104_FT_COMP4_OPA3_DAC1:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA5,0.875V,0.775V,0.0V,VR1);
                break;
            case 18: // COMP4 OPA4(+) / DAC2(-)
                pin_check=checkPortBit(2,0x20,0x41); // PB0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP4_OPA4_DAC2:START,PT104_FT_COMP4_OPA4_DAC2:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PB0,0.875V,0.775V,0.0V,VR1);
                break;
            case 19: // COMP4 COMP3_INP2(+) / PA0(-)
                pin_check=checkPortBit(3,0x45,0x10,0x41); // PD5,PA0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP4_COMP3_INP2_PA0:START,PT104_FT_COMP4_COMP3_INP2_PA0:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA0,1.500V,1.500V,0.0V,VR1);
                LOGIC_DRIVE_PIN(PA0,DRIVE_ENABLE,HIGH);
                LOGIC_SET_DRV_LEVEL(PD5,1.550V,1.450V,0.0V,VR1);
                break;
            case 20: // COMP4 TS(+) / PA0(-)
                pin_check=checkPortBit(2,0x10,0x41); // PA0,PD1
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP4_TS_PA0:START,PT104_FT_COMP4_TS_PA0:END,1,TS_500K);
                LOGIC_SET_DRV_LEVEL(PA0,1.077V,0.700V,0.0V,VR1);
                break;
            }
            if(pin_check==0)
            {
                sprintf(_C_comp_st,"COMP_FUNC_CASE%02d_SKIP_MISSING_PIN",item);
                WRITELN(_C_comp_st);
                continue;
            }
            WAIT(3MS);
            sprintf(_C_comp_st,"PT104_FT_COMP_FUNC:CASE%02d_ST",item);
            sprintf(_C_comp_sp,"PT104_FT_COMP_FUNC:CASE%02d_SP",item);
            RUN_PATTERN(_C_comp_st,_C_comp_sp,1,TS_COMP100);
        }


        //////////////////// OFFSET：四个COMP，三封装共同路径 ////////////////////
        // 示例两点±10mV。COMP4实测正端参考后扫负端，排除OPA4自身offset。
        LOGIC_DRIVE_PIN(COMP_STIM_PINS,DRIVE_DISABLE);
        for(int comp=1;comp<=4;comp++)
        {
            switch(comp)
            {
            case 1: // WINMODE共享COMP2正输入，三封装均用PA1/PA0
                pin_check=checkPortBit(3,0x11,0x10,0x41);
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP1_WIN_PA1_PA0:START,PT104_FT_COMP1_WIN_PA1_PA0:END,1,TS_500K);
                strcpy(_C_comp_p,"PA1"); strcpy(_C_comp_n,"PA0");
                break;
            case 2: // 直接外部输入
                pin_check=checkPortBit(3,0x11,0x12,0x41);
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP2_PA1_PA2:START,PT104_FT_COMP2_PA1_PA2:END,1,TS_500K);
                strcpy(_C_comp_p,"PA1"); strcpy(_C_comp_n,"PA2");
                break;
            case 3: // 直接外部输入
                pin_check=checkPortBit(3,0x15,0x16,0x41);
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP3_PA5_PA6:START,PT104_FT_COMP3_PA5_PA6:END,1,TS_500K);
                strcpy(_C_comp_p,"PA5"); strcpy(_C_comp_n,"PA6");
                break;
            case 4: // OPA4固定参考，PB10实测其实际输出；PA0两点卡限
                pin_check=checkPortBit(4,0x20,0x10,0x2A,0x41);
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP4_OPA4_PA0_REF:START,PT104_FT_COMP4_OPA4_PA0_REF:END,1,TS_500K);
                strcpy(_C_comp_p,"PB0"); strcpy(_C_comp_n,"PA0");
                break;
            }
            if(pin_check==0)
            {
                sprintf(_C_comp_st,"COMP%d_OFFSET_NO_VALID_ROUTE",comp);
                C_ASSIGN(GB1,1);
                C_COMPARE(GB1,DOWN_LIMIT=0,UP_LIMIT=0,LOG_ALIAS=_C_comp_st);
                continue;
            }
            if(comp==4)
            {
                LOGIC_PPMU_FV(PB0,1.650V,E1,I5,WAIT=3MS);
                LOGIC_PPMU_FI(PB10,0uA,E1,I1,WAIT=3MS);
                LOGIC_PPMU_MV(PB10,DOWN_LIMIT=1.600V,UP_LIMIT=1.700V,MEAS_LOOP=4,AVG,LOG_ALIAS=COMP4_REF_V,LOG_UNIT=V);
                C_ASSIGN(GB1,PB10); // 每个site自己的实测正端参考
                C_SUB(GB1,0.010);
                LOGIC_PPMU_FV(PA0,GB1,E1,I5,WAIT=3MS); // 负端低于正端，输出应H
                RUN_PATTERN(PT104_FT_COMP_OFFSET_CHECK:C4_HIGH_ST,PT104_FT_COMP_OFFSET_CHECK:C4_HIGH_SP,1,TS_COMP100);
                C_ADD(GB1,0.020);
                LOGIC_PPMU_FV(PA0,GB1,E1,I5,WAIT=3MS); // 负端高于正端，输出应L
                RUN_PATTERN(PT104_FT_COMP_OFFSET_CHECK:C4_LOW_ST,PT104_FT_COMP_OFFSET_CHECK:C4_LOW_SP,1,TS_COMP100);
            }
            else
            {
                LOGIC_PPMU_FV(_C_comp_n,1.650V,E1,I5);
                LOGIC_PPMU_FV(_C_comp_p,1.640V,E1,I5,WAIT=3MS);
                sprintf(_C_comp_st,"PT104_FT_COMP_OFFSET_CHECK:C%d_LOW_ST",comp);
                sprintf(_C_comp_sp,"PT104_FT_COMP_OFFSET_CHECK:C%d_LOW_SP",comp);
                RUN_PATTERN(_C_comp_st,_C_comp_sp,1,TS_COMP100);
                LOGIC_PPMU_FV(_C_comp_p,1.660V,E1,I5,WAIT=3MS);
                sprintf(_C_comp_st,"PT104_FT_COMP_OFFSET_CHECK:C%d_HIGH_ST",comp);
                sprintf(_C_comp_sp,"PT104_FT_COMP_OFFSET_CHECK:C%d_HIGH_SP",comp);
                RUN_PATTERN(_C_comp_st,_C_comp_sp,1,TS_COMP100);
            }
        }
        LOGIC_DISCONNECT_PPMU_PIN(COMP_OFFSET_PINS,ALL_SITE_ON);
        LOGIC_SET_DRIVE_MODE_PIN(COMP_OFFSET_PINS,NORMAL,ALL_SITE_ON);

        //////////////////// 延迟：固定参考，只翻转比较器直接输入 ////////////////////
        for(int comp=1;comp<=4;comp++)
        {
            LOGIC_DRIVE_PIN(COMP_STIM_PINS,DRIVE_DISABLE);
            switch(comp)
            {
            case 1: // WINMODE共享COMP2正输入，三封装均用PA1/PA0
                pin_check=checkPortBit(3,0x11,0x10,0x41);
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP1_WIN_PA1_PA0:START,PT104_FT_COMP1_WIN_PA1_PA0:END,1,TS_500K);
                strcpy(_C_comp_p,"PA1"); strcpy(_C_comp_n,"PA0");
                break;
            case 2: // 直接外部输入
                pin_check=checkPortBit(3,0x11,0x12,0x41);
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP2_PA1_PA2:START,PT104_FT_COMP2_PA1_PA2:END,1,TS_500K);
                strcpy(_C_comp_p,"PA1"); strcpy(_C_comp_n,"PA2");
                break;
            case 3: // 直接外部输入
                pin_check=checkPortBit(3,0x15,0x16,0x41);
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP3_PA5_PA6:START,PT104_FT_COMP3_PA5_PA6:END,1,TS_500K);
                strcpy(_C_comp_p,"PA5"); strcpy(_C_comp_n,"PA6");
                break;
            case 4: // OPA4固定参考，PB10实测其实际输出；PA0两点卡限
                pin_check=checkPortBit(3,0x20,0x10,0x41);
                if(pin_check==0)break;
                RUN_PATTERN(PT104_FT_COMP4_OPA4_PA0_REF:START,PT104_FT_COMP4_OPA4_PA0_REF:END,1,TS_500K);
                strcpy(_C_comp_p,"PA0"); strcpy(_C_comp_n,"PB0");
                break;
            }
            if(pin_check==0)
            {
                sprintf(_C_comp_st,"COMP%d_DELAY_NO_VALID_ROUTE",comp);
                C_ASSIGN(GB1,1);
                C_COMPARE(GB1,DOWN_LIMIT=0,UP_LIMIT=0,LOG_ALIAS=_C_comp_st);
                continue;
            }
            LOGIC_SET_DRV_LEVEL(_C_comp_n,1.650V,1.650V,0.0V,VR1);
            LOGIC_DRIVE_PIN(_C_comp_n,DRIVE_ENABLE,HIGH);
            LOGIC_SET_DRV_LEVEL(_C_comp_p,1.750V,1.550V,0.0V,VR1);
            WAIT(3MS);
            LOGIC_DRIVE_PIN(_C_comp_p,DRIVE_DISABLE);
            sprintf(_C_comp_st,"PT104_FT_COMP_DELAY%d:START",comp);
            sprintf(_C_comp_sp,"PT104_FT_COMP_DELAY%d:END",comp);
            RUN_PATTERN(_C_comp_st,_C_comp_sp,1,TS_COMP100);
        }
        //////////////////// WINDOW：两组均采用三封装共有引脚 ////////////////////
        if(checkPortBit(5,0x11,0x10,0x12,0x41,0x17)==1)
        {
            LOGIC_DRIVE_PIN(COMP_STIM_PINS,DRIVE_DISABLE);
            RUN_PATTERN(PT104_FT_COMP_WIN12_CFG:START,PT104_FT_COMP_WIN12_CFG:END,1,TS_500K);
            LOGIC_SET_DRV_LEVEL(PA0,1.000V,1.000V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PA0,DRIVE_ENABLE,HIGH);
            LOGIC_SET_DRV_LEVEL(PA2,2.000V,2.000V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PA2,DRIVE_ENABLE,HIGH);
            LOGIC_SET_DRV_LEVEL(PA1,0.950V,0.950V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PA1,DRIVE_ENABLE,HIGH);
            WAIT(3MS);
            RUN_PATTERN(PT104_FT_COMP_WIN12_CHECK:BELOW_ST,PT104_FT_COMP_WIN12_CHECK:BELOW_SP,1,TS_COMP100);
            LOGIC_SET_DRV_LEVEL(PA1,1.500V,1.500V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PA1,DRIVE_ENABLE,HIGH);
            WAIT(3MS);
            RUN_PATTERN(PT104_FT_COMP_WIN12_CHECK:INSIDE_ST,PT104_FT_COMP_WIN12_CHECK:INSIDE_SP,1,TS_COMP100);
            LOGIC_SET_DRV_LEVEL(PA1,2.050V,2.050V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PA1,DRIVE_ENABLE,HIGH);
            WAIT(3MS);
            RUN_PATTERN(PT104_FT_COMP_WIN12_CHECK:ABOVE_ST,PT104_FT_COMP_WIN12_CHECK:ABOVE_SP,1,TS_COMP100);
        }
        else
        {
            C_ASSIGN(GB1,1);
            C_COMPARE(GB1,DOWN_LIMIT=0,UP_LIMIT=0,LOG_ALIAS=COMP_WIN12_NO_VALID_ROUTE);
        }
        if(checkPortBit(5,0x20,0x16,0x10,0x22,0x41)==1)
        {
            LOGIC_DRIVE_PIN(COMP_STIM_PINS,DRIVE_DISABLE);
            RUN_PATTERN(PT104_FT_COMP_WIN34_CFG:START,PT104_FT_COMP_WIN34_CFG:END,1,TS_500K);
            LOGIC_SET_DRV_LEVEL(PA6,1.000V,1.000V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PA6,DRIVE_ENABLE,HIGH);
            LOGIC_SET_DRV_LEVEL(PA0,2.000V,2.000V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PA0,DRIVE_ENABLE,HIGH);
            LOGIC_SET_DRV_LEVEL(PB0,0.950V,0.950V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PB0,DRIVE_ENABLE,HIGH);
            WAIT(3MS);
            RUN_PATTERN(PT104_FT_COMP_WIN34_CHECK:BELOW_ST,PT104_FT_COMP_WIN34_CHECK:BELOW_SP,1,TS_COMP100);
            LOGIC_SET_DRV_LEVEL(PB0,1.500V,1.500V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PB0,DRIVE_ENABLE,HIGH);
            WAIT(3MS);
            RUN_PATTERN(PT104_FT_COMP_WIN34_CHECK:INSIDE_ST,PT104_FT_COMP_WIN34_CHECK:INSIDE_SP,1,TS_COMP100);
            LOGIC_SET_DRV_LEVEL(PB0,2.050V,2.050V,0.0V,VR1);
            LOGIC_DRIVE_PIN(PB0,DRIVE_ENABLE,HIGH);
            WAIT(3MS);
            RUN_PATTERN(PT104_FT_COMP_WIN34_CHECK:ABOVE_ST,PT104_FT_COMP_WIN34_CHECK:ABOVE_SP,1,TS_COMP100);
        }
        else
        {
            C_ASSIGN(GB1,1);
            C_COMPARE(GB1,DOWN_LIMIT=0,UP_LIMIT=0,LOG_ALIAS=COMP_WIN34_NO_VALID_ROUTE);
        }
        LOGIC_DRIVE_PIN(COMP_STIM_PINS,DRIVE_DISABLE,LOW,ALL_SITE_ON);
        RUN_PATTERN(PT104_FT_COMP_OFF:START,PT104_FT_COMP_OFF:END,1,TS_500K);
        LOGIC_DISCONNECT_PPMU_PIN(COMP_ALL_USED,ALL_SITE_ON);
        CALL_MACRO POWER_OFF();
    }
    CONDITION
        IF_FAIL
            REJECT_BIN =57;
@@END_PLAN


@@PLAN Power_After_test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;		//Must add for system further expanding future.
	REMARK             = Power_After_test;
	
	//////////////////////////////STOP0///////////////////////////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s013_st,Trigger_Num:s013_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);// MR/LPR
	RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);// NORMAL
	RUN_PATTERN(Trigger_Num:s002_st,Trigger_Num:s002_sp,1,VIH_5MHZ);// SLEEP/STOP/STANDBY
	LOGIC_FORCE_DPS(VCC, _C_VCC_MAX, 2.5MA, I4, WAIT=3MS);
	WAIT(100MS);
	LOGIC_DPS_MI(VCC, DOWN_LIMIT=0.5UA,UP_LIMIT=2500UA, MEAS_LOOP=100,AVG);
	C_ASSIGN(GB30, VCC);
	C_MUL(GB30, 1000000);
	C_COMPARE(GB30, DOWN_LIMIT=0.5, UP_LIMIT=2500, UNIT=UA, LOG_ALIAS=STOP0_After, LOG_UNIT=uA);
	//C_ASSIGN(GB31, GB30);
	
	
	CALL_MACRO POWER_OFF();
	
	//////////////////////////////STOP1///////////////////////////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s013_st,Trigger_Num:s013_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s002_st,Trigger_Num:s002_sp,1,VIH_5MHZ);// MR/LPR
	RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);// NORMAL
	RUN_PATTERN(Trigger_Num:s002_st,Trigger_Num:s002_sp,1,VIH_5MHZ);// SLEEP/STOP/STANDBY
	LOGIC_FORCE_DPS(VCC, _C_VCC_MAX, 2.5MA, I4, WAIT=3MS);
	WAIT(100MS);
	LOGIC_DPS_MI(VCC, DOWN_LIMIT=0.5UA,UP_LIMIT=2500UA, MEAS_LOOP=100,AVG);
	C_ASSIGN(GB30, VCC);
	C_MUL(GB30, 1000000);
	C_COMPARE(GB30, DOWN_LIMIT=0.5, UP_LIMIT=2500, UNIT=UA, LOG_ALIAS=STOP1_After, LOG_UNIT=uA);
	//C_ASSIGN(GB31, GB30);
	
	
	CALL_MACRO POWER_OFF();
	
	//////////////////////////////STANDBY///////////////////////////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_MAX);

	RUN_PATTERN(TRIGGER_HL:START,TRIGGER_HL:END,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s222_st,Trigger_Num:s222_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s013_st,Trigger_Num:s013_sp,1,VIH_5MHZ);
	RUN_PATTERN(Trigger_Num:s002_st,Trigger_Num:s002_sp,1,VIH_5MHZ);// MR/LPR
	RUN_PATTERN(Trigger_Num:s001_st,Trigger_Num:s001_sp,1,VIH_5MHZ);// NORMAL
	RUN_PATTERN(Trigger_Num:s003_st,Trigger_Num:s003_sp,1,VIH_5MHZ);// SLEEP/STOP/STANDBY
	LOGIC_FORCE_DPS(VCC, _C_VCC_MAX, 200UA, I3, WAIT=3MS);
	WAIT(100MS);
	LOGIC_DPS_MI(VCC, DOWN_LIMIT=0.5UA,UP_LIMIT=28UA, MEAS_LOOP=100,AVG);
	C_ASSIGN(GB30, VCC);
	C_MUL(GB30, 1000000);
	C_COMPARE(GB30, DOWN_LIMIT=0.5, UP_LIMIT=28, UNIT=UA, LOG_ALIAS=STANDBY_After, LOG_UNIT=uA);
	C_ASSIGN(GB32, GB30);
	
	C_SUB(GB32,GB31);
	C_COMPARE(GB32, DOWN_LIMIT=-0.5, UP_LIMIT=0.5, LOG_ALIAS=I_STANDBY_DELTA, LOG_UNIT=uA, BinNo=41);
	
	
	CALL_MACRO POWER_OFF();
	


	CONDITION
		IF_FAIL
		REJECT_BIN =31;
@@END_PLAN


@@PLAN Initialization
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Initialization; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_bulk_erase_nm:START,fbist_bulk_erase_nm:END,1,TS_5MHZ);

	RUN_PATTERN(fbist_bulk_read_allf_nm:START,fbist_bulk_read_allf_nm:END,1,TS_5MHZ);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 9;
@@END_PLAN

@@PLAN Bootloader
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Bootloader; 

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 

	RUN_PATTERN(PY32F420_Btl_260327_V1_0:START,PY32F420_Btl_260327_V1_0:END,1,TS_5MHZ);

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 9;
@@END_PLAN

/*
@@PLAN DCScan_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = DCScan_Test;
	
	//special_mark
	//if(strcmp(Sys_PJ_NAME,"L_PY32F420AC2CT7_25C_V00_50_8SS100_FT.PJ")==0)
	//{		
		CALL_MACRO POWER_ON(_C_VCC_TYP);

		//RUN_PATTERN(dc_scan_scan1_test:START,dc_scan_scan1_test:END,2,tp_setup);
		//RUN_PATTERN(dc_scan_scan2_test:START,dc_scan_scan2_test:END,2,tp_setup);
		//RUN_PATTERN(dc_scan_scan3_test:START,dc_scan_scan3_test:END,2,tp_setup);
		//RUN_PATTERN(dc_scan_scan4_test:START,dc_scan_scan4_test:END,2,tp_setup);

		CALL_MACRO POWER_OFF();
	//}
	CONDITION
		IF_FAIL 
		REJECT_BIN = 9;
@@END_PLAN


@@PLAN ACScan_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = ACScan_Test;
	
	//special_mark
	//if(strcmp(Sys_PJ_NAME,"L_PY32F420AC2CT7_25C_V00_50_8SS100_FT.PJ")==0)
	//{	
		CALL_MACRO POWER_ON(_C_VCC_TYP);
		
		WAIT(3MS); 

		RUN_PATTERN(ac_scan_setup:START,ac_scan_setup:END,2,tp_acscan);
		
		//RUN_PATTERN(ac_scan_chain1_test:START,ac_scan_chain1_test:END,2,tp_acscan);
		RUN_PATTERN(ac_scan_scan_test_1:START,ac_scan_scan_test_1:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan2_test:START,ac_scan_scan2_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan3_test:START,ac_scan_scan3_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan4_test:START,ac_scan_scan4_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan5_test:START,ac_scan_scan5_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan6_test:START,ac_scan_scan6_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan7_test:START,ac_scan_scan7_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan8_test:START,ac_scan_scan8_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan9_test:START,ac_scan_scan9_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan10_test:START,ac_scan_scan10_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan11_test:START,ac_scan_scan11_test:END,2,tp_acscan);
		//RUN_PATTERN(ac_scan_scan12_test:START,ac_scan_scan12_test:END,2,tp_acscan);	
		
		CALL_MACRO POWER_OFF();
	//}

	CONDITION
		IF_FAIL 
		REJECT_BIN = 9;
@@END_PLAN*/

@@PLAN Mbist_Test
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Mbist_Test; 

	/////////////////////////////////////////////////////////////

  
	CALL_MACRO POWER_ON(_C_VCC_TYP);
	WAIT(5MS);

	LOGIC_SET_FREE_RUN_CLOCK_PIN(PD0, 16000000);
	WAIT(3MS);
	
	RUN_PATTERN(PT104_CAN_EN:START,PT104_CAN_EN:END,1,TS_5MHZ);	
	WAIT(1MS);
	RUN_PATTERN(MemoryBist_P1:START,MemoryBist_P1:END,2,tp_mbist);
	
	LOGIC_SET_FREE_RUN_CLOCK_PIN(NULL, 16000000); 
	
	CALL_MACRO POWER_OFF();

  
	CONDITION
		IF_FAIL 
		REJECT_BIN = 39;
@@END_PLAN



@@PLAN Trimdata_Rewrite
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Trimdata_Rewrite; 

	////////////////////////complete///////////////////////////
	CALL_MACRO POWER_ON(_C_VCC_TYP);

	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_FT:START,fbist_page_erase_FT:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_FT:START,fbist_page_prog_FT:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_FT:START,fbist_page_read_FT:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_option0:START,fbist_page_erase_option0:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_option0_PA14_CLK:START,fbist_page_prog_option0_PA14_CLK:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_option0_PA14_CLK:START,fbist_page_read_option0_PA14_CLK:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_option1:START,fbist_page_erase_option1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_option1:START,fbist_page_prog_option1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_option1:START,fbist_page_read_option1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_trim0:START,fbist_page_erase_trim0:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_trim0:START,fbist_page_prog_trim0:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_trim0:START,fbist_page_read_trim0:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_trim1:START,fbist_page_erase_trim1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_prog_trim1:START,fbist_page_prog_trim1:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_read_trim1:START,fbist_page_read_trim1:END,1,TS_5MHZ); 

	//RUN_PATTERN(fbist_page_erase_factory23:START,fbist_page_erase_factory23:END,1,TS_5MHZ); 

	//RUN_PATTERN(fbist_page_prog_factory23:START,fbist_page_prog_factory23:END,1,TS_5MHZ); 

	//RUN_PATTERN(fbist_page_read_factory23:START,fbist_page_read_factory23:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF();

	CONDITION
		IF_FAIL 
		REJECT_BIN = 59;
@@END_PLAN


unsigned char const CRC8_TAB[256]={
    0x00, 0x07, 0x0E, 0x09, 0x1C, 0x1B, 0x12, 0x15, 0x38, 0x3F, 0x36, 0x31,
    0x24, 0x23, 0x2A, 0x2D, 0x70, 0x77, 0x7E, 0x79, 0x6C, 0x6B, 0x62, 0x65,
    0x48, 0x4F, 0x46, 0x41, 0x54, 0x53, 0x5A, 0x5D, 0xE0, 0xE7, 0xEE, 0xE9,
    0xFC, 0xFB, 0xF2, 0xF5, 0xD8, 0xDF, 0xD6, 0xD1, 0xC4, 0xC3, 0xCA, 0xCD,
    0x90, 0x97, 0x9E, 0x99, 0x8C, 0x8B, 0x82, 0x85, 0xA8, 0xAF, 0xA6, 0xA1,
    0xB4, 0xB3, 0xBA, 0xBD, 0xC7, 0xC0, 0xC9, 0xCE, 0xDB, 0xDC, 0xD5, 0xD2,
    0xFF, 0xF8, 0xF1, 0xF6, 0xE3, 0xE4, 0xED, 0xEA, 0xB7, 0xB0, 0xB9, 0xBE,
    0xAB, 0xAC, 0xA5, 0xA2, 0x8F, 0x88, 0x81, 0x86, 0x93, 0x94, 0x9D, 0x9A,
    0x27, 0x20, 0x29, 0x2E, 0x3B, 0x3C, 0x35, 0x32, 0x1F, 0x18, 0x11, 0x16,
    0x03, 0x04, 0x0D, 0x0A, 0x57, 0x50, 0x59, 0x5E, 0x4B, 0x4C, 0x45, 0x42,
    0x6F, 0x68, 0x61, 0x66, 0x73, 0x74, 0x7D, 0x7A, 0x89, 0x8E, 0x87, 0x80,
    0x95, 0x92, 0x9B, 0x9C, 0xB1, 0xB6, 0xBF, 0xB8, 0xAD, 0xAA, 0xA3, 0xA4,
    0xF9, 0xFE, 0xF7, 0xF0, 0xE5, 0xE2, 0xEB, 0xEC, 0xC1, 0xC6, 0xCF, 0xC8,
    0xDD, 0xDA, 0xD3, 0xD4, 0x69, 0x6E, 0x67, 0x60, 0x75, 0x72, 0x7B, 0x7C,
    0x51, 0x56, 0x5F, 0x58, 0x4D, 0x4A, 0x43, 0x44, 0x19, 0x1E, 0x17, 0x10,
    0x05, 0x02, 0x0B, 0x0C, 0x21, 0x26, 0x2F, 0x28, 0x3D, 0x3A, 0x33, 0x34,
    0x4E, 0x49, 0x40, 0x47, 0x52, 0x55, 0x5C, 0x5B, 0x76, 0x71, 0x78, 0x7F,
    0x6A, 0x6D, 0x64, 0x63, 0x3E, 0x39, 0x30, 0x37, 0x22, 0x25, 0x2C, 0x2B,
    0x06, 0x01, 0x08, 0x0F, 0x1A, 0x1D, 0x14, 0x13, 0xAE, 0xA9, 0xA0, 0xA7,
    0xB2, 0xB5, 0xBC, 0xBB, 0x96, 0x91, 0x98, 0x9F, 0x8A, 0x8D, 0x84, 0x83,
    0xDE, 0xD9, 0xD0, 0xD7, 0xC2, 0xC5, 0xCC, 0xCB, 0xE6, 0xE1, 0xE8, 0xEF,
    0xFA, 0xFD, 0xF4, 0xF3
};

unsigned char GetCRC8(unsigned char  *ucPtr, unsigned char ucLen)
{
    unsigned char ucIndex;
    unsigned char ucCRC8 = 0;

    while (ucLen--)
    {
        ucIndex = ucCRC8 ^ (*ucPtr++);
        ucCRC8 = CRC8_TAB[ucIndex];
    }
   return (~ucCRC8);
}



@@PLAN Pgm_FTId_Read
	SITE_SEQUENCE      = OFF;
	DISABLE_BY_MARK_NO = NULL;
	S_SETUP_FILE       = c:\set.dat;
	REMARK             = Pgm_Cp3Id_Read; 

    //******************vrefbuf1p024**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF1P024_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf1p024_w_p_st, fbist_page_prog_uid:vrefbuf1p024_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf1p024_r_p_st, fbist_page_read_uid:vrefbuf1p024_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF1P024_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf1p024_w_n_st, fbist_page_prog_uid:vrefbuf1p024_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf1p024_r_n_st, fbist_page_read_uid:vrefbuf1p024_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefbuf2p048**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF2P048_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p048_w_p_st, fbist_page_prog_uid:vrefbuf2p048_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p048_r_p_st, fbist_page_read_uid:vrefbuf2p048_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF2P048_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p048_w_n_st, fbist_page_prog_uid:vrefbuf2p048_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p048_r_n_st, fbist_page_read_uid:vrefbuf2p048_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefbuf2p5**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF2P5_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p5_w_p_st, fbist_page_prog_uid:vrefbuf2p5_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p5_r_p_st, fbist_page_read_uid:vrefbuf2p5_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF2P5_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p5_w_n_st, fbist_page_prog_uid:vrefbuf2p5_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p5_r_n_st, fbist_page_read_uid:vrefbuf2p5_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefbuf2p9**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF2P9_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p9_w_p_st, fbist_page_prog_uid:vrefbuf2p9_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p9_r_p_st, fbist_page_read_uid:vrefbuf2p9_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF2P9_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf2p9_w_n_st, fbist_page_prog_uid:vrefbuf2p9_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf2p9_r_n_st, fbist_page_read_uid:vrefbuf2p9_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    //******************vrefbuf4p096**************************
    CALL_MACRO write_pat_temp_arry(VREFBUF4P096_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf4p096_w_p_st, fbist_page_prog_uid:vrefbuf4p096_w_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf4p096_r_p_st, fbist_page_read_uid:vrefbuf4p096_r_p_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);

    CALL_MACRO Bitwise_not_arry(VREFBUF4P096_W); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:vrefbuf4p096_w_n_st, fbist_page_prog_uid:vrefbuf4p096_w_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_read_uid:vrefbuf4p096_r_n_st, fbist_page_read_uid:vrefbuf4p096_r_n_sp, PA13, GB1, BIT_COUNT=16, SERIAL,MSB_LSB,DATA1=H,DATA0=L,FAST_MODE,VERIFY_DATA);


    CALL_MACRO write_pat_temp_fixed(0xFFFFFFFF); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:KEY_ST, fbist_page_prog_uid:KEY_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    CALL_MACRO write_pat_temp_fixed(0xFFFFFFFF); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:DE_ST, fbist_page_prog_uid:DE_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    CALL_MACRO write_pat_temp_fixed(0xFFFFFFFF); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PA_ST, fbist_page_prog_uid:PA_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    CALL_MACRO write_pat_temp_fixed(0xFFFFFFFF); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PB_ST, fbist_page_prog_uid:PB_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    CALL_MACRO write_pat_temp_fixed(0xFFFFFFFF); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PC_ST, fbist_page_prog_uid:PC_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);
    CALL_MACRO write_pat_temp_fixed(0xFFFFFFFF); // data
    LOGIC_WRITE_PATTERN_MEMORY(fbist_page_prog_uid:PD_ST, fbist_page_prog_uid:PD_SP, PA13, GB1, BIT_COUNT=32, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);

	CALL_MACRO POWER_ON(_C_VCC_TYP);

	////////////////////////erase///////////////////////////
	RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	RUN_PATTERN(set_all_final_vposp:START,set_all_final_vposp:END,1,TS_5MHZ); 

	RUN_PATTERN(fbist_page_erase_FT:START,fbist_page_erase_FT:END,1,TS_5MHZ); 
	RUN_PATTERN(fbist_page_erase_uid:START,fbist_page_erase_uid:END,1,TS_5MHZ); 
	////////////////////////program/////////////////////////
	RUN_PATTERN(fbist_page_prog_FT:START,fbist_page_prog_FT:END,1,TS_5MHZ); 
	RUN_PATTERN(fbist_page_prog_uid:START,fbist_page_prog_uid:END,1,TS_5MHZ); 

	/////////////////////////read//////////////////////////
	RUN_PATTERN(fbist_page_read_FT:START,fbist_page_read_FT:END,1,TS_5MHZ); 

	CALL_MACRO POWER_OFF(); 

	CONDITION
		IF_FAIL 
		REJECT_BIN = 60;
@@END_PLAN




@@PLAN OTP_test
		SITE_SEQUENCE=OFF;
		DISABLE_BY_MARK_NO = NULL; //y:unsigned int(0~49),NULL:NOT USE
		S_SETUP_FILE=c:\set.ttt;   //string,30 char
		REMARK=Read_Triming ;          //string, 200 char
		//int sn_get_from_iic[SiteNum][8];    

		int r=0;
		int  k; 	     
		int  j;
		int  addr;
		char buffer[2000];
		

	////////////////////////complete///////////////////////////
	//CALL_MACRO POWER_ON(_C_VCC_MAX);

	//RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);

	//RUN_PATTERN(PT104_epv_test_nm:START,PT104_epv_test_nm:END,1,TS_5MHZ); 

	//CALL_MACRO POWER_OFF();
				
		
		CALL_MACRO POWER_ON(_C_VCC_TYP);
		WAIT(3MS);        
		RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);  
		
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
		for(r=0x00;r<0x20;r++)  
		{          
			GB[0+T_SOCKET*64]=0X00+r; 
			addr=GB[0+T_SOCKET*64];
			PRINT_LOG(Addr=, GB1);    
			C_COMPARE(GB1, UP_LIMIT=2048, DOWN_LIMIT=0.0,LOG_ALIAS=ADD,HEX);    
			LOGIC_WRITE_PATTERN_MEMORY(otp_read:START2, otp_read:END2, PA13, GB1, BIT_COUNT=8, SERIAL,MSB_LSB,FAST_MODE,VERIFY_DATA);         

			LOGIC_SET_AC_DATALOG(otp_read:START1,otp_read:END,LOG_ENABLE_ALL,AC_IGNORE_FAIL);         //read 0x000000                                                                                                                                                            
			RUN_PATTERN(otp_read:START,otp_read:END,1,TS_5MHZ);                                                                                                                                                                                                                    
			LOGIC_READ_LOG(uid_read, PA13,2048, 1,BIN,TRIG_PINNAME=TRIGPIN);                                                     
			PRINT_TEXT("uid_read");                                                     
			//DAQ_ARRAY_TRANSFER(uid_read, 4, 64, 8, "1", "8,7,6,5,4,3,2,1", UP_LIMIT=1024, DOWN_LIMIT=0 ,HEX);                                                     

			//data in                                                                                                                                                                                                                                                        
			for(j=0;j<256;j++)//page_byte
			{
				main_data[T_SOCKET][j]=0;
				for(k=0;k<8;k++)
				{
					main_data[T_SOCKET][j] += ((int)Sys_SW_BUFFER_DATA[T_SOCKET][8*j+k]<<(7-k));
				} 
			}

			//PRINT IN
			for(j=0;j<256/4;j++)
			{      
				int index;
				//index=(j/2)*2+1-(j%2);
				index=((j%2==0)?(j+1):(j-1));
				sprintf(buffer,"0x%02X%02X: %02X %02X %02X %02X",addr,j*4,main_data[T_SOCKET][4*index+0],main_data[T_SOCKET][4*index+1],main_data[T_SOCKET][4*index+2],main_data[T_SOCKET][4*index+3]);
				WRITELN(buffer);

			}

		}
	}

		RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ);                                                  
		CALL_MACRO POWER_OFF();           

		CONDITION
			IF_FAIL     
			REJECT_BIN=16;
@@END_PLAN                




@@PLAN NM_Data_Read
      SITE_SEQUENCE=OFF;
      DISABLE_BY_MARK_NO = NULL; //y:unsigned int(0~49),NULL:NOT USE
      S_SETUP_FILE=c:\set.ttt;   //string,30 char
      REMARK=Read_Triming ;          //string, 200 char
 
      
      int temp[128];
      int page_count=512;
      int page_byte=256;
      int main_data[512][256];
      int r=0;
      int i=0;
   	  int  k; 	     
   	  int  j;
      char buffer[60000];
      FILE *fp1;
      char filepath[255];
      sprintf(filepath,".\\S%d_main.txt",0);
      fp1=fopen(filepath,"w");	  
   	  
   	   CALL_MACRO POWER_ON(_C_VCC_TYP);
			 WAIT(10MS);   	     	  
   	   PRINT_TEXT("PT104_NM_read");
    	 PRINT_TEXT("PT104_256KBytes adrr=0x0800 0000-0x0803 FFFF");   
       RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);
  	   WAIT(3MS); 
       LOGIC_SET_AC_DATALOG(fbist_capture_nm_bank0:START,fbist_capture_nm_bank0:END1,LOG_ENABLE_ALL,AC_IGNORE_FAIL);         //read 0x000000 
       RUN_PATTERN(fbist_capture_nm_bank0:START,fbist_capture_nm_bank0:END1,1,TS_5MHZ);  
       LOGIC_READ_LOG(uid_read, PA13,2048, 1,BIN,TRIG_PINNAME=TRIGPIN);                                                     
       PRINT_TEXT("uid_read");     
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
         for(j=0;j<256;j++)//j=page_byte
   	     {
   	       main_data[0][j]=0;
           for(k=0;k<8;k++)
           {
           main_data[0][j] += ((int)Sys_SW_BUFFER_DATA[T_SOCKET][8*j+k]<<(7-k));
           } 
         }
	}
        //data printf to file 
    fprintf(fp1,"===================================Site %d===================================\n",0);
    fprintf(fp1,"  -user-    0x0 0x1 0x2 0x3 0x4 0x5 0x6 0x7 0x8 0x9 0xA 0xB 0xC 0xD 0xE 0xF\n");
        
   
      for(j=0;j<16;j++)
      {      
         fprintf(fp1,"0x080%05X:",j*16);

         for(k=0;k<16;k++)
         {            
            int index=(k/8)*8 + 7 - (k%8);
            fprintf(fp1,"  %02X",main_data[i][16*j+index]);
         }
         fprintf(fp1,"\n");
      }
        
       
        
           
      for(int r=1;r<512;r++)  //512
      { 
     
            
     LOGIC_SET_AC_DATALOG(fbist_capture_nm_bank0:START2,fbist_capture_nm_bank0:END2,LOG_ENABLE_ALL,AC_IGNORE_FAIL);         //read 0x000000 
     RUN_PATTERN(fbist_capture_nm_bank0:START2,fbist_capture_nm_bank0:END2,1,TS_5MHZ);  
     LOGIC_READ_LOG(uid_read, PA13,2048, 1,BIN,TRIG_PINNAME=TRIGPIN);        
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;   
      for(j=0;j<256;j++)
   	     {
   	       main_data[0][j]=0;
           for(k=0;k<8;k++)
           {
           main_data[0][j] += ((int)Sys_SW_BUFFER_DATA[T_SOCKET][8*j+k]<<(7-k));
           } 
         }
        //data printf to file 
	}
   
      for(j=0;j<16;j++)
      {      
         fprintf(fp1,"0x080%05X:",r*256+j*16);

         for(k=0;k<16;k++)
         { 
            
            int index=(k/8)*8 + 7 - (k%8);
            fprintf(fp1,"  %02X",main_data[0][16*j+index]);
         }
         fprintf(fp1,"\n");
      }
      

     }
     fclose(fp1);
       PRINT_TEXT("read NM close");  
        CALL_MACRO POWER_OFF();       
      //////////////////////////////BANK1//////////////////////////////////////////
      
                                                        
   	  CALL_MACRO POWER_ON(_C_VCC_TYP);
      
      sprintf(filepath,".\\S%d_main.txt",1);
      fp1=fopen(filepath,"w"); 
 
       RUN_PATTERN(enter_fbist_mode:START,enter_fbist_mode:END,1,TS_5MHZ);
  	   WAIT(3MS); 
  	   
       LOGIC_SET_AC_DATALOG(fbist_capture_nm_bank1:START,fbist_capture_nm_bank1:END1,LOG_ENABLE_ALL,AC_IGNORE_FAIL);         //read 0x000000 
       RUN_PATTERN(fbist_capture_nm_bank1:START,fbist_capture_nm_bank1:END1,1,TS_5MHZ);  
       LOGIC_READ_LOG(uid_read, PA13,2048, 1,BIN,TRIG_PINNAME=TRIGPIN);                                                     
       PRINT_TEXT("uid_read");     
        
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
         for(j=0;j<256;j++)//j=page_byte
   	     {
   	       main_data[0][j]=0;
           for(k=0;k<8;k++)
           {
           main_data[0][j] += ((int)Sys_SW_BUFFER_DATA[T_SOCKET][8*j+k]<<(7-k));
           } 
         }
	}
         
        //data printf to file 
    fprintf(fp1,"===================================Site %d===================================\n",0);
    fprintf(fp1,"  -user-    0x0 0x1 0x2 0x3 0x4 0x5 0x6 0x7 0x8 0x9 0xA 0xB 0xC 0xD 0xE 0xF\n");
        
   
      for(j=0;j<16;j++)
      {      
         fprintf(fp1,"0x080%05X:",j*16);

         for(k=0;k<16;k++)
         {            
            int index=(k/8)*8 + 7 - (k%8);
            fprintf(fp1,"  %02X",main_data[0][16*j+index]);
         }
         fprintf(fp1,"\n");
      }
        
       
        
           
      for(int r=1;r<512;r++)  //512
      { 
     
            
     LOGIC_SET_AC_DATALOG(fbist_capture_nm_bank1:START2,fbist_capture_nm_bank1:END2,LOG_ENABLE_ALL,AC_IGNORE_FAIL);         //read 0x000000 
     RUN_PATTERN(fbist_capture_nm_bank1:START2,fbist_capture_nm_bank1:END2,1,TS_5MHZ);  
     LOGIC_READ_LOG(uid_read, PA13,2048, 1,BIN,TRIG_PINNAME=TRIGPIN);        
            
        //data printf to file 
	for(T_SOCKET=0;T_SOCKET<Sys_TEST_DIE;T_SOCKET++)
	{
		if (Sys_ActiveSite[T_SOCKET] == 0)continue;
         for(j=0;j<256;j++)//j=page_byte
   	     {
   	       main_data[0][j]=0;
           for(k=0;k<8;k++)
           {
           main_data[0][j] += ((int)Sys_SW_BUFFER_DATA[T_SOCKET][8*j+k]<<(7-k));
           } 
         }
	}
   
      for(j=0;j<16;j++)
      {      
         fprintf(fp1,"0x080%05X:",r*256+j*16);

         for(k=0;k<16;k++)
         { 
            
            int index=(k/8)*8 + 7 - (k%8);
            fprintf(fp1,"  %02X",main_data[0][16*j+index]);
         }
         fprintf(fp1,"\n");
      }
      

     }
     fclose(fp1);
       PRINT_TEXT("read NM close");  
 
 
     RUN_PATTERN(exit_fbist_mode:START,exit_fbist_mode:END,1,TS_5MHZ);  
      CALL_MACRO POWER_OFF();                                                                                                                                    
       
    CONDITION
      IF_FAIL   
      REJECT_BIN=16;
@@END_PLAN    

 
@@BOOKING

	Os_Test; 
	//sealring_Test;
	Hsi_Pre_Check;
	HSI_Trim_Test;
	DAC_Trim_Test;
	Trimdata_Read;
	Pdr_Trim;
	Vrefbuf1P024_Trim;
	Vrefbuf2P048_Trim;
	Vrefbuf2P5_Trim;
	Vrefbuf2P9_Trim;
	Vrefbuf4P096_Trim;
	Read_UID; 
	Trimdata_Write;
	Vref0P8_Verify;    
	Vrefint_Verify;    
	Iref1U_Verify;     
	Ts_30C_Verify;     
	Mr_Vddd_Dc_Verify; 
	Pdr_Verify;
	Vrefbuf1P024_Verify; 
	Vrefbuf2P048_Verify; 
	Vrefbuf2P5_Verify;   
	Vrefbuf2P9_Verify;   
	Vrefbuf4P096_Verify; 
	SRAM_CKB_Test;    
	PWR_CP1_Test;     
	FLASH_160M_Test;  
	FLASH_RWW_Test; 
	Down_load_test;
	Power_test;
	OPA_test;
	//OPA_test_1;
	IO_leakage;
	IO_Rpd_Rpu;
	IO_VOH_2P7V;
	IO_VOL_2P7V; 
	IO_VIL_VIH;
	ADC1_VCC_Test;
	ADC2_VCC_Test;
	ADC_AWG;
	DAC_test;
	//DAC_Buffon_test;
	Clock_check_Test;  
	PLL_check;
	PVD_Test;
	RCC_Test;
	RTC_Test;
	Exti_Test;
	Iwdg_Test;
	Hsi_Setup_Test;
	Lsi_Iwdg_Test;
	Lptim_Test;
	COMP_Test;
	Power_After_test;
	//DCScan_Test;
	//ACScan_Test;
	Mbist_Test; 
	Initialization;
	Bootloader;
	Trimdata_Rewrite;          
	Pgm_FTId_Read;             

	//OTP_test;
	//NM_Data_Read;
  
@@END_BOOKING