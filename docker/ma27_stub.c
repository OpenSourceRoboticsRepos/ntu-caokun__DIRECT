/* Link-time stand-in for HSL MA27 (licensed, registration-only download).
 * OOQP's QpGenSparseMa27 links against these Fortran symbols. DIRECT's DDP
 * optimizer never calls OOQP; only the Teach-Repeat-Replan baseline
 * (spatial_optimizer.cpp) does. If anything calls MA27, abort loudly. */
#include <stdio.h>
#include <stdlib.h>
static void die(const char *f) {
  fprintf(stderr, "[ma27_stub] %s called: HSL MA27 is not available in this image "
                  "(the TRR baseline QP needs the real libma27.a)\n", f);
  abort();
}
void ma27id_(void) { die("ma27id"); }
void ma27ad_(void) { die("ma27ad"); }
void ma27bd_(void) { die("ma27bd"); }
void ma27cd_(void) { die("ma27cd"); }
