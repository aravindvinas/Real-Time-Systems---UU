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

/*
C only runs after A and B are finished
*/
A[] (JobC.OnCPU1 or JobC.OnCPU2) imply (A_done and B_done)

/*
D only runs after B is finished
*/
A[] (JobD.OnCPU1 or JobD.OnCPU2) imply B_done

/*
E only runs after D is finished
*/
A[] (JobE.OnCPU1 or JobE.OnCPU2) imply D_done

