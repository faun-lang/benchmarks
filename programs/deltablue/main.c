// DeltaBlue: solve constraints incrementally, on a chain of equalities and on scaled pairs.
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

// Strengths, strongest first: a smaller number is stronger.
enum { REQUIRED = -800, PREFERRED = -400, STRONG_DEFAULT = -200, NORMAL = 0, WEAKEST = 10000 };

typedef enum { EDIT, STAY, EQUALITY, SCALE } Kind;
typedef enum { NONE, FORWARD, BACKWARD } Direction;

typedef struct Constraint Constraint;

typedef struct {
    Constraint **items;
    size_t count, capacity;
} List;

typedef struct {
    long value;
    List constraints;
    Constraint *determined_by;
    long mark;
    int walk_strength;
    bool stay;
} Variable;

// A constraint runs forward from `from` to `to`, backward, or not at all. An
// edit or a stay constraint has only `to`. A scale constraint keeps
// to = from * scale + offset.
struct Constraint {
    Kind kind;
    int strength;
    Direction direction;
    Variable *from, *to, *scale, *offset;
};

static long marks;
static List made;

static void push(List *list, Constraint *c) {
    if (list->count == list->capacity) {
        list->capacity = list->capacity ? 2 * list->capacity : 4;
        list->items = realloc(list->items, list->capacity * sizeof *list->items);
    }
    list->items[list->count++] = c;
}

static Constraint *pop(List *list) { return list->items[--list->count]; }

static void fail(const char *message) {
    fprintf(stderr, "%s\n", message);
    exit(1);
}

static Variable *input(const Constraint *c) { return c->direction == FORWARD ? c->from : c->to; }
static Variable *output(const Constraint *c) { return c->direction == BACKWARD ? c->from : c->to; }

static void attach(Constraint *c) {
    Variable *ends[] = {c->from, c->to, c->scale, c->offset};
    for (int i = 0; i < 4; i++)
        if (ends[i]) push(&ends[i]->constraints, c);
}

static void detach(Constraint *c) {
    Variable *ends[] = {c->from, c->to, c->scale, c->offset};
    for (int i = 0; i < 4; i++) {
        Variable *v = ends[i];
        if (!v) continue;
        size_t kept = 0;
        for (size_t j = 0; j < v->constraints.count; j++)
            if (v->constraints.items[j] != c) v->constraints.items[kept++] = v->constraints.items[j];
        v->constraints.count = kept;
        if (v->determined_by == c) v->determined_by = NULL;
    }
    c->direction = NONE;
}

// Towards the end that is not marked, or else the weaker end, if the
// constraint is stronger than that end.
static Direction choose(const Constraint *c, long mark) {
    Variable *from = c->from, *to = c->to;
    bool forward = !from || from->mark == mark
                   || (to->mark != mark && from->walk_strength <= to->walk_strength);
    Variable *out = forward ? to : from;
    if (out->mark == mark || c->strength >= out->walk_strength) return NONE;
    return forward ? FORWARD : BACKWARD;
}

static void execute(Constraint *c) {
    Variable *from = c->from, *to = c->to;
    if (c->kind == EQUALITY) {
        if (c->direction == FORWARD) to->value = from->value;
        else from->value = to->value;
    } else if (c->kind == SCALE) {
        if (c->direction == FORWARD) to->value = from->value * c->scale->value + c->offset->value;
        else from->value = (to->value - c->offset->value) / c->scale->value;
    }
}

// Gives the output the strength and stay its inputs give it, and works it out
// where it stays.
static void recalculate(Constraint *c) {
    Variable *out = output(c);
    if (c->kind == EDIT || c->kind == STAY) {
        out->walk_strength = c->strength;
        out->stay = c->kind == STAY;
        return;
    }
    Variable *in = input(c);
    out->walk_strength = in->walk_strength > c->strength ? in->walk_strength : c->strength;
    out->stay = in->stay && (c->kind != SCALE || (c->scale->stay && c->offset->stay));
    if (out->stay) execute(c);
}

static void mark_inputs(Constraint *c, long mark) {
    if (c->from) input(c)->mark = mark;
    if (c->scale) c->scale->mark = mark;
    if (c->offset) c->offset->mark = mark;
}

// The satisfied constraints on `v`, but for the one that determines it.
static void push_consumers(List *todo, Variable *v) {
    for (size_t i = 0; i < v->constraints.count; i++) {
        Constraint *c = v->constraints.items[i];
        if (c != v->determined_by && c->direction != NONE) push(todo, c);
    }
}

// Works out the strengths downstream of `c`, which was just satisfied.
static void propagate(Constraint *c, long mark) {
    List todo = {0};
    push(&todo, c);
    while (todo.count) {
        Constraint *d = pop(&todo);
        if (output(d)->mark == mark) fail("a cycle of constraints");
        recalculate(d);
        push_consumers(&todo, output(d));
    }
    free(todo.items);
}

// Satisfies `c` if it can, and returns the constraint it overrode.
static Constraint *satisfy(Constraint *c, long mark) {
    c->direction = choose(c, mark);
    if (c->direction == NONE) {
        if (c->strength == REQUIRED) fail("a required constraint left unsatisfied");
        return NULL;
    }
    mark_inputs(c, mark);
    Variable *out = output(c);
    Constraint *overridden = out->determined_by;
    if (overridden) overridden->direction = NONE;
    out->determined_by = c;
    propagate(c, mark);
    out->mark = mark;
    return overridden;
}

static void add(Constraint *c) {
    long mark = ++marks;
    Constraint *overridden = satisfy(c, mark);
    while (overridden) overridden = satisfy(overridden, mark);
}

// An unsatisfied constraint and where the walk found it, so that the sort
// keeps equal strengths in that order: qsort need not be stable.
typedef struct {
    Constraint *constraint;
    size_t position;
} Found;

static int by_strength(const void *a, const void *b) {
    const Found *x = a, *y = b;
    if (x->constraint->strength != y->constraint->strength)
        return x->constraint->strength < y->constraint->strength ? -1 : 1;
    return (x->position > y->position) - (x->position < y->position);
}

// Takes `c` away, works out the strengths downstream of its output again, and
// adds back what that left unsatisfied, strongest first.
static void remove_constraint(Constraint *c) {
    Variable *v = output(c);
    detach(c);
    v->determined_by = NULL;
    v->walk_strength = WEAKEST;
    v->stay = true;
    List todo = {0}, unsatisfied = {0};
    while (true) {
        for (size_t i = 0; i < v->constraints.count; i++) {
            Constraint *d = v->constraints.items[i];
            if (d->direction == NONE) {
                push(&unsatisfied, d);
            } else if (d != v->determined_by) {
                recalculate(d);
                push(&todo, d);
            }
        }
        if (!todo.count) break;
        v = output(pop(&todo));
    }
    Found *found = malloc(unsatisfied.count * sizeof *found);
    for (size_t i = 0; i < unsatisfied.count; i++) found[i] = (Found){unsatisfied.items[i], i};
    qsort(found, unsatisfied.count, sizeof *found, by_strength);
    for (size_t i = 0; i < unsatisfied.count; i++) add(found[i].constraint);
    free(todo.items);
    free(unsatisfied.items);
    free(found);
}

static Constraint *constrain(Constraint c) {
    Constraint *constraint = malloc(sizeof *constraint);
    *constraint = c;
    push(&made, constraint);
    attach(constraint);
    add(constraint);
    return constraint;
}

static Constraint *edit(Variable *v) {
    return constrain((Constraint){.kind = EDIT, .strength = PREFERRED, .to = v});
}

static void destroy(Constraint *c) {
    if (c->direction != NONE) remove_constraint(c);
    else detach(c);
}

// The constraints to run, in order, when the variable `edit` holds changes.
static List make_plan(Constraint *edit) {
    long mark = ++marks;
    List plan = {0}, todo = {0};
    push(&todo, edit);
    while (todo.count) {
        Constraint *c = pop(&todo);
        Variable *out = output(c), *in = c->from ? input(c) : NULL;
        if (out->mark != mark && (!in || in->mark == mark || in->stay || !in->determined_by)) {
            push(&plan, c);
            out->mark = mark;
            push_consumers(&todo, out);
        }
    }
    free(todo.items);
    return plan;
}

static void run(List plan) {
    for (size_t i = 0; i < plan.count; i++) execute(plan.items[i]);
}

// Sets `v` to `value` ten times through an edit constraint, and lets it go.
static void change(Variable *v, long value) {
    Constraint *c = edit(v);
    List plan = make_plan(c);
    for (int i = 0; i < 10; i++) {
        v->value = value;
        run(plan);
    }
    destroy(c);
    free(plan.items);
}

static Variable *variables(size_t count) {
    Variable *v = calloc(count, sizeof *v);
    for (size_t i = 0; i < count; i++) {
        v[i].walk_strength = WEAKEST;
        v[i].stay = true;
    }
    return v;
}

static void release(Variable *v, size_t count) {
    for (size_t i = 0; i < count; i++) free(v[i].constraints.items);
    free(v);
    for (size_t i = 0; i < made.count; i++) free(made.items[i]);
    made.count = 0;
}

// A chain of `n` equalities held at its end, its start edited 100 times.
static void chain(long n) {
    marks = 1;
    Variable *v = variables(n + 1);
    for (long i = 0; i < n; i++)
        constrain((Constraint){.kind = EQUALITY, .strength = REQUIRED, .from = &v[i], .to = &v[i + 1]});
    constrain((Constraint){.kind = STAY, .strength = STRONG_DEFAULT, .to = &v[n]});
    Constraint *c = edit(&v[0]);
    List plan = make_plan(c);
    for (long i = 0; i < 100; i++) {
        v[0].value = i;
        run(plan);
    }
    destroy(c);
    printf("chain: %ld marks, end value %ld\n", marks, v[n].value);
    free(plan.items);
    release(v, n + 1);
}

static long sum_ends(const Variable *v, long n) {
    long sum = 0;
    for (long i = 0; i < n; i++) sum += v[2 + 2 * i + 1].value;
    return sum;
}

// `n` pairs, each the other scaled by a shared scale and offset, which change.
// Variable 0 is the scale, 1 the offset, and pair i is 2 + 2i and 3 + 2i.
static void projection(long n) {
    marks = 1;
    Variable *v = variables(2 + 2 * n);
    Variable *scale = &v[0], *offset = &v[1];
    scale->value = 10;
    offset->value = 1000;
    for (long i = 0; i < n; i++) {
        Variable *from = &v[2 + 2 * i], *to = &v[3 + 2 * i];
        from->value = to->value = i + 1;
        constrain((Constraint){.kind = STAY, .strength = NORMAL, .to = from});
        constrain((Constraint){
            .kind = SCALE, .strength = REQUIRED, .from = from, .to = to, .scale = scale, .offset = offset});
    }
    Variable *from = &v[2 * n], *to = &v[2 * n + 1];
    change(from, 17);
    long first = to->value;
    change(to, 1050);
    long second = from->value;
    change(scale, 5);
    long third = sum_ends(v, n);
    change(offset, 2000);
    printf("projection: %ld marks, values %ld %ld %ld %ld\n", marks, first, second, third, sum_ends(v, n));
    release(v, 2 + 2 * n);
}

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 100;
    chain(n);
    projection(n);
    free(made.items);
}
