# Access log

Reads a web server's access log and finds the pages that sent the most bytes. It measures reading text a line at a time, splitting and parsing it, and a hash map keyed by text, in the format that servers such as Apache and nginx write.

The input is a log line for each request, such as `203.0.113.7 - - [06/Dec/2026:10:15:32 +0000] "GET /news/3 HTTP/1.1" 200 512`, and the size is the number of lines. One line in a hundred is damaged, and a few pages get most of the requests. A line can be read if it has two quotes, three words between them, and a status and a size after them, the size a number or `-` for nothing sent; the program counts the lines it cannot read rather than stopping at them. It prints the number of pages, of requests whose status is 500 or more, and of lines it could not read, then the ten pages that sent the most bytes, the most first and by path where as many, each with its bytes, requests and path separated by tabs.

C, C++, Rust, Go and Zig read a line at a time and copy each new path to keep it in the map. Faun and Goose read the whole log first, which shows in their memory, and Goose's map keeps slices of it, so no path is copied. C keeps the pages in a hash table of its own, open addressing with linear probing, and parses each part of a line with `sscanf`.
