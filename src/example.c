/*
 * 第1回の例題．授業中に観察するコードであり，採点対象ではない．
 * make example で生成したアセンブリと機械語を確認する．
 */

int calc(int a, int b, int c)
{
    return (a + b) & c;
}

int pair_sum(const int *a)
{
    return a[0] + a[1];
}
