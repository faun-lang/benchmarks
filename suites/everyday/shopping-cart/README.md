# Shopping cart

Adds to a cart and removes from it, saves it, and goes back to what was saved. The question is what a saved cart is when the one in use changes. In Faun a value never changes, so saving is just keeping it. Elsewhere a saved cart has to be a copy, or the next change would alter both. In C++ copying a `std::vector` of items copies each name's `std::string` too. Goose copies each saved cart onto the top of one stack, so going back copies the last one off it.

The size is the number of changes. One in ten saves the cart, and as many go back.
