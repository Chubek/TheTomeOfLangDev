#include "s7.h"

#include <stdio.h>
#include <string.h>

int main(int argc, char **argv)
{
    if (argc != 3 || (strcmp(argv[1], "run") != 0
                     && strcmp(argv[1], "dump") != 0
                     && strcmp(argv[1], "emit-c") != 0)) {
        fputs("usage: scheme-vm {run|dump|emit-c} source.scm\n", stderr);
        return 2;
    }

    s7_scheme *s7 = s7_init();
    s7_load(s7, "tool.scm");
    s7_pointer tool = s7_name_to_value(s7, "tool");
    if (!s7_is_procedure(tool)) {
        fputs("could not load tool.scm; run from support/scheme-vm\n", stderr);
        return 2;
    }

    s7_pointer mode = s7_make_string(s7, argv[1]);
    unsigned int mode_root = s7_gc_protect(s7, mode);
    s7_pointer path = s7_make_string(s7, argv[2]);
    unsigned int path_root = s7_gc_protect(s7, path);
    s7_pointer result = s7_call(s7, tool, s7_list(s7, 2, mode, path));
    s7_gc_unprotect_at(s7, path_root);
    s7_gc_unprotect_at(s7, mode_root);
    return s7_is_integer(result) ? (int)s7_integer(result) : 1;
}
