# Hashmap

Puts three quarters of n keys into an open-addressing hash table with linear probing, deletes a third of them, leaving tombstones, puts in the last quarter, and looks all n up, the keys mixed by SplitMix64's finalizer. It measures random reads and writes in arrays that outgrow the caches, and the table's growth.

The size is n; hbench's is 2,000,000. Each language writes the table itself, as three arrays of keys, values and slot states, rebuilt when seven tenths of the slots are taken, at twice the size unless tombstones are most of them. Faun keeps them as a record of three lists and its counts, each list updated in place, and a new table's keys and values start as zeros where C's are left as `malloc` gives them.
