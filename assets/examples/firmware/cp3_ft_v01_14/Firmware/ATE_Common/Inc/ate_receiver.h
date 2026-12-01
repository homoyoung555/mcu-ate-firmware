#ifndef ATE_RECEIVER_H
#define ATE_RECEIVER_H

#include <stdint.h>

/* 每次 TIM2 更新中断只读取一次触发脚。
 * 前四次采样依次检查 1、0、1、0，后八次采样读取数据的 bit7 到 bit0。
 * 此文件没有 GPIO、TIM 或芯片头文件，420 和以后 430 共用这一份状态机。 */
typedef enum
{
    ATE_RX_HEADER_1,
    ATE_RX_HEADER_0,
    ATE_RX_HEADER_1_AGAIN,
    ATE_RX_HEADER_0_AGAIN,
    ATE_RX_DATA,
    ATE_RX_COMPLETE,
    ATE_RX_REJECTED
} ATE_ReceiverState;

typedef struct
{
    ATE_ReceiverState state;
    uint8_t value;
    uint8_t data_bits_received;
} ATE_Receiver;

extern volatile ATE_Receiver g_ate_receiver;

void ATE_ReceiverReset(volatile ATE_Receiver *receiver);
void ATE_ReceiverSample(volatile ATE_Receiver *receiver, uint8_t pin_level);

#endif
