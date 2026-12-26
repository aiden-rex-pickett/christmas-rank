# Christmas Rank

This was just a silly idea I had during christmas about how to prioritize things in your wish list. It is basically just mergesort but you as the user for each comparison. So the user inputs a wish list, and then the progeram asks them a series of comparisons of the form do you prefer gift A over gift B, or have no preference. After about $O(n \log n)$ comparisons, the program returns the user a list ordered by preference.

### Downsides

Human decisions do not follow the transitive property. So if a human prefers gift $A$ over gift $B$, and gift $B$ over gift $C$, they may not prefer gift $A$ over gift $C$, as they could prefer $A$ to $B$ and $B$ to $C$ for different reasons.

### Ideas For Improvment

 - Allow them to add on to the existing gift lift after the inital sorting, by using binary insertion.
 - Instead of having them pick between a large mass of their whole list, a preprocessing step of seperating all gifts into buckets (Something like "high", "medium", and "low") would do well. Then the effect of the human nontransitivity would only be bucket-local and affect orderings within the highest priority gifts only, and not between gifts of different priority.
