#ifndef ATE_COMP_430_H
#define ATE_COMP_430_H
#include <stdint.h>

/* 19后四字段：实例、INP脚、INM脚、OUT脚。均为已确认外部通路。
 * 正常保持硬件直出并连续接参；只在失败时返回0，不发布通用HH。 */
uint8_t ATE430_CompRun(void);
uint8_t ATE430_CompOutputActive(void);
#endif
