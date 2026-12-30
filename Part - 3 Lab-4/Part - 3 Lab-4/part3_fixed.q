// No deadlock except normal termination
A[] deadlock imply (Producer.done and Buffer.done and Consumer.done)

// Normal termination is reachable
E<> (Producer.done and Buffer.done and Consumer.done)

