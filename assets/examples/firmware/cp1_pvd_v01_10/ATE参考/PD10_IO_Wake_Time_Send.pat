SET_DEC_FILE "pin.dec"

HEADER
PD10;

SPM_PATTERN(PD10_IO_Wake_Time_Send) {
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
  // byte05 = 0x06
  *1*RPT 632;
  *0*RPT 422;
  *1*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *0*RPT 422;
  *1*RPT 422;
  *1*RPT 422;
  *0*RPT 502;
  *0*RPT 1000;
END:
  *X*;
  *X*STOP;
}
