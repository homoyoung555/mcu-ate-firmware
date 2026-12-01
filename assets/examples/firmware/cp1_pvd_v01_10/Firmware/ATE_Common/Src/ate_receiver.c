#include "ate_receiver.h"

volatile ATE_Receiver g_ate_receiver;

void ATE_ReceiverReset(volatile ATE_Receiver *receiver)
{
    receiver->value = 0U;
    receiver->data_bits_received = 0U;
    receiver->state = ATE_RX_HEADER_1;
}

void ATE_ReceiverSample(volatile ATE_Receiver *receiver, uint8_t pin_level)
{
    /* 和 420 原 TIM_CHOOSE 的状态顺序对应，不更改前导和位序。 */
    switch (receiver->state)
    {
        case ATE_RX_HEADER_1:
            if (pin_level == 1U)
            {
                receiver->state = ATE_RX_HEADER_0;
            }
            else
            {
                receiver->state = ATE_RX_REJECTED;
            }
            break;

        case ATE_RX_HEADER_0:
            if (pin_level == 0U)
            {
                receiver->state = ATE_RX_HEADER_1_AGAIN;
            }
            else
            {
                receiver->state = ATE_RX_REJECTED;
            }
            break;

        case ATE_RX_HEADER_1_AGAIN:
            if (pin_level == 1U)
            {
                receiver->state = ATE_RX_HEADER_0_AGAIN;
            }
            else
            {
                receiver->state = ATE_RX_REJECTED;
            }
            break;

        case ATE_RX_HEADER_0_AGAIN:
            if (pin_level == 0U)
            {
                receiver->state = ATE_RX_DATA;
            }
            else
            {
                receiver->state = ATE_RX_REJECTED;
            }
            break;

        case ATE_RX_DATA:
            /* 第一次数据采样写 bit7，最后一次写 bit0。 */
            receiver->value |= (uint8_t)(pin_level << (7U - receiver->data_bits_received));
            receiver->data_bits_received++;

            if (receiver->data_bits_received == 8U)
            {
                receiver->state = ATE_RX_COMPLETE;
            }
            break;

        case ATE_RX_COMPLETE:
        case ATE_RX_REJECTED:
        default:
            /* 完成或前导错误以后不再采样，等待接收函数停表及复位状态。 */
            break;
    }
}
