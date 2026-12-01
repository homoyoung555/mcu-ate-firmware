SET_DEC_FILE "pin.dec"

HEADER

PE3,PE5;

SPM_PATTERN(PE3_PE5_Compare) {

HH_ST:
  *XX*TS1;
  *XX*RPT 100;
  *XX*RPT 100;
  *HH*;
  *HH*;
  *HH*RPT 100;
  *HH*;
  *XX*;
  *XX*;
HH_SP:
  *XX*;

HL_ST:
  *XX*TS1;
  *XX*RPT 100;
  *XX*RPT 100;
  *HL*;
  *HL*;
  *HL*RPT 100;
  *HL*;
  *XX*;
  *XX*;
HL_SP:
  *XX*;

LH_ST:
  *XX*TS1;
  *XX*RPT 100;
  *XX*RPT 100;
  *LH*;
  *LH*;
  *LH*RPT 100;
  *LH*;
  *XX*;
  *XX*;
LH_SP:
  *XX*;

LL_ST:
  *XX*TS1;
  *XX*RPT 100;
  *XX*RPT 100;
  *LL*;
  *LL*;
  *LL*RPT 100;
  *LL*;
  *XX*;
  *XX*;
LL_SP:
  *XX*;
  *XX*STOP;
}
