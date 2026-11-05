/*
 * 第1回のレポート課題．このファイルは変更しないこと．
 * make task で生成した task.s と task.dump を分析する．
 */

int scalar_task(int x, int y, int z)
{
    return (x - y) | z;
}

int array_task(const int *a)
{
    return a[2] - a[0];
}
