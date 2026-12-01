SET_DEC_FILE "pin.dec"

HEADER

PA0;

SPM_PATTERN(Trigger_HL_5mS) {

  *X*TS1;
  *1*RPT 25000;
  *0*RPT 25000;
  *X*STOP;
}
