/*
Can all 9 jobs finish? (use trace option Fastest)
*/
E<> done_counter == 9

/*
Can they finish within 14 time units?
*/
E<> done_counter == 9 and y <= 14

/*
Can they finish in less than 14 time units?
*/
E<> done_counter == 9 and y < 14

