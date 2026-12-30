/*
Can all 5 jobs finish? (use trace option Fastest)
*/
E<> done_counter == 5

/*
Can they finish within 8 time units?
*/
E<> done_counter == 5 and y <= 8

/*
Can they finish in less than 8 time units?
*/
E<> done_counter == 5 and y < 8

