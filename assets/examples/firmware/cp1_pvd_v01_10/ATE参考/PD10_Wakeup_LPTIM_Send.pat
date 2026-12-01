SET_DEC_FILE "pin.dec"

HEADER
PD10;

SPM_PATTERN(PD10_Wakeup_LPTIM_Send) {
START:
  *X*TS1;
  // byte01 = 0x01
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 502;
  *0*RPT 2500;
  // byte02 = 0x0D
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *1*RPT 502;
  *0*RPT 1000;
  // byte03 = 0x02
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 502;
  *0*RPT 1000;
  // byte04 = 0x01
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 502;
  *0*RPT 1000;
  // byte05 = 0x80
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 502;
  *0*RPT 1000;
  // byte06 = 0x02
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 502;
  *0*RPT 1000;
  // byte07 = 0x0A
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 502;
  *0*RPT 1000;
  // byte08 = 0x01
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 502;
  *0*RPT 1000;
  // byte09 = 0x01
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 502;
  *0*RPT 1000;
  // byte10 = 0x01
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 502;
  *0*RPT 1000;
  // byte11 = 0x02
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 502;
  *0*RPT 1000;
  // byte12 = 0x01
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 502;
  *0*RPT 1000;
  // byte13 = 0x03
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *1*RPT 502;
  *0*RPT 1000;
  // byte14 = 0xFF
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *1*RPT 422;
  *1*RPT 422;
  *1*RPT 422;
  *1*RPT 422;
  *1*RPT 422;
  *1*RPT 422;
  *1*RPT 502;
  *0*RPT 1000;
END:
  *X*;
  *X*STOP;
}
