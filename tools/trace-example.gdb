set pagination off
tbreak *calc
continue

echo \ncalc entry\n
x/i $pc
printf "a0 = %d\na1 = %d\na2 = %d\n", $a0, $a1, $a2
stepi

echo \nafter add\n
x/i $pc
printf "a0 = %d\na1 = %d\na2 = %d\n", $a0, $a1, $a2
stepi

echo \nafter and (before ret)\n
x/i $pc
printf "a0 = %d\na1 = %d\na2 = %d\n", $a0, $a1, $a2
printf "return value: a0 = %d\n", $a0
kill
quit 0
