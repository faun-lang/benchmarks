// CD: aircraft collision detection, 200 frames of N aircraft flying in pairs,
// with a red-black tree for the state, the voxels and the sets seen.
// A C translation of Are We Fast Yet's benchmarks/C++/src/cd.h (BSD-3-Clause,
// Purdue University and Apple, from WebKit's JetStream), changed to take its
// number of aircraft as an argument and print the collisions it counted.
// AWFY's templates become one tree whose keys and values are unions, with
// the comparison as a function pointer, and its Vector a growable array.
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define MIN_X 0.0
#define MIN_Y 0.0
#define MAX_X 1000.0
#define MAX_Y 1000.0
#define MIN_Z 0.0
#define MAX_Z 10.0
#define PROXIMITY_RADIUS 1.0
#define GOOD_VOXEL_SIZE (PROXIMITY_RADIUS * 2.0)

// A growable array of `T`, as AWFY's som/vector.h: ten slots, then doubled.
#define VECTOR(Name, T)                                                     \
    typedef struct {                                                        \
        T *items;                                                           \
        size_t size, capacity;                                              \
    } Name;                                                                 \
    static void Name##_append(Name *v, T item) {                            \
        if (v->size == v->capacity) {                                       \
            v->capacity = v->capacity == 0 ? 10 : v->capacity * 2;          \
            v->items = realloc(v->items, v->capacity * sizeof(T));          \
        }                                                                   \
        v->items[v->size++] = item;                                         \
    }

typedef struct {
    double x, y;
} Vector2D;

typedef struct {
    double x, y, z;
} Vector3D;

static int compare_numbers(double a, double b) {
    if (a == b) return 0;
    if (a < b) return -1;
    if (a > b) return 1;
    // We say that NaN is smaller than non-NaN.
    if (a == a) return 1;
    return -1;
}

static Vector2D v2_plus(Vector2D a, Vector2D b) { return (Vector2D){a.x + b.x, a.y + b.y}; }
static Vector2D v2_minus(Vector2D a, Vector2D b) { return (Vector2D){a.x - b.x, a.y - b.y}; }

static int v2_compare(Vector2D a, Vector2D b) {
    int result = compare_numbers(a.x, b.x);
    if (result != 0) return result;
    return compare_numbers(a.y, b.y);
}

static Vector3D v3_plus(Vector3D a, Vector3D b) { return (Vector3D){a.x + b.x, a.y + b.y, a.z + b.z}; }
static Vector3D v3_minus(Vector3D a, Vector3D b) { return (Vector3D){a.x - b.x, a.y - b.y, a.z - b.z}; }
static double v3_dot(Vector3D a, Vector3D b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static double v3_squared_magnitude(Vector3D a) { return v3_dot(a, a); }
static double v3_magnitude(Vector3D a) { return sqrt(v3_squared_magnitude(a)); }
static Vector3D v3_times(Vector3D a, double k) { return (Vector3D){a.x * k, a.y * k, a.z * k}; }

typedef int32_t CallSign;

typedef struct {
    CallSign callsign;
    Vector3D pos_one, pos_two;
} Motion;

typedef struct {
    CallSign callsign;
    Vector3D position;
} Aircraft;

typedef struct {
    CallSign aircraft_a, aircraft_b;
    Vector3D position;
} Collision;

VECTOR(Motions, Motion)
VECTOR(Frame, Aircraft)
VECTOR(Collisions, Collision)
VECTOR(CallSigns, CallSign)
VECTOR(MotionSets, Motions *)

// --- the red-black tree, as AWFY's ------------------------------------------

typedef union {
    CallSign callsign;
    Vector2D voxel;
} Key;

typedef union {
    Vector3D position;
    bool flag;
    Motions *motions;
} Value;

enum { RED, BLACK };

typedef struct Node {
    Key key;
    Value value;
    struct Node *left, *right, *parent;
    int color;
} Node;

typedef struct {
    Node *root;
    int (*compare)(Key, Key);
} Tree;

static int compare_callsigns(Key a, Key b) {
    return a.callsign == b.callsign ? 0 : a.callsign < b.callsign ? -1 : 1;
}

static int compare_voxels(Key a, Key b) { return v2_compare(a.voxel, b.voxel); }

static Node *tree_minimum(Node *x) {
    while (x->left != NULL) x = x->left;
    return x;
}

static Node *successor(Node *x) {
    if (x->right != NULL) return tree_minimum(x->right);
    Node *y = x->parent;
    while (y != NULL && x == y->right) {
        x = y;
        y = y->parent;
    }
    return y;
}

static void free_nodes(Node *node) {
    if (node == NULL) return;
    free_nodes(node->left);
    free_nodes(node->right);
    free(node);
}

static void tree_free(Tree *tree) { free_nodes(tree->root); }

static void left_rotate(Tree *tree, Node *x) {
    Node *y = x->right;
    // Turn y's left subtree into x's right subtree.
    x->right = y->left;
    if (y->left != NULL) y->left->parent = x;
    // Link x's parent to y.
    y->parent = x->parent;
    if (x->parent == NULL) {
        tree->root = y;
    } else if (x == x->parent->left) {
        x->parent->left = y;
    } else {
        x->parent->right = y;
    }
    // Put x on y's left.
    y->left = x;
    x->parent = y;
}

static void right_rotate(Tree *tree, Node *y) {
    Node *x = y->left;
    // Turn x's right subtree into y's left subtree.
    y->left = x->right;
    if (x->right != NULL) x->right->parent = y;
    // Link y's parent to x.
    x->parent = y->parent;
    if (y->parent == NULL) {
        tree->root = x;
    } else if (y == y->parent->left) {
        y->parent->left = x;
    } else {
        y->parent->right = x;
    }
    x->right = y;
    y->parent = x;
}

// Sets `key` to `value`. Returns whether it was there before, with its old
// value in `old` if so.
static bool tree_put(Tree *tree, Key key, Value value, Value *old) {
    Node *y = NULL;
    Node *x = tree->root;
    while (x != NULL) {
        y = x;
        int comparison = tree->compare(key, x->key);
        if (comparison < 0) {
            x = x->left;
        } else if (comparison > 0) {
            x = x->right;
        } else {
            if (old != NULL) *old = x->value;
            x->value = value;
            return true;
        }
    }
    Node *z = malloc(sizeof *z);
    *z = (Node){.key = key, .value = value, .parent = y, .color = RED};
    if (y == NULL) {
        tree->root = z;
    } else if (tree->compare(key, y->key) < 0) {
        y->left = z;
    } else {
        y->right = z;
    }

    x = z;
    while (x != tree->root && x->parent->color == RED) {
        if (x->parent == x->parent->parent->left) {
            Node *u = x->parent->parent->right;
            if (u != NULL && u->color == RED) {
                // Case 1
                x->parent->color = BLACK;
                u->color = BLACK;
                x->parent->parent->color = RED;
                x = x->parent->parent;
            } else {
                if (x == x->parent->right) {
                    // Case 2
                    x = x->parent;
                    left_rotate(tree, x);
                }
                // Case 3
                x->parent->color = BLACK;
                x->parent->parent->color = RED;
                right_rotate(tree, x->parent->parent);
            }
        } else {
            // Same as "then" clause with "right" and "left" exchanged.
            Node *u = x->parent->parent->left;
            if (u != NULL && u->color == RED) {
                // Case 1
                x->parent->color = BLACK;
                u->color = BLACK;
                x->parent->parent->color = RED;
                x = x->parent->parent;
            } else {
                if (x == x->parent->left) {
                    // Case 2
                    x = x->parent;
                    right_rotate(tree, x);
                }
                // Case 3
                x->parent->color = BLACK;
                x->parent->parent->color = RED;
                left_rotate(tree, x->parent->parent);
            }
        }
    }
    tree->root->color = BLACK;
    return false;
}

static Node *find_node(Tree *tree, Key key) {
    Node *current = tree->root;
    while (current != NULL) {
        int comparison = tree->compare(key, current->key);
        if (comparison == 0) return current;
        current = comparison < 0 ? current->left : current->right;
    }
    return NULL;
}

static Value *tree_get(Tree *tree, Key key) {
    Node *node = find_node(tree, key);
    return node == NULL ? NULL : &node->value;
}

static bool is_black(Node *node) { return node == NULL || node->color == BLACK; }

static void remove_fixup(Tree *tree, Node *x, Node *x_parent) {
    while (x != tree->root && is_black(x)) {
        if (x == x_parent->left) {
            // The text points out that w cannot be null. The reason is not
            // obvious from simply looking at the code; it comes about from
            // the properties of the red-black tree.
            Node *w = x_parent->right;
            if (w->color == RED) {
                // Case 1
                w->color = BLACK;
                x_parent->color = RED;
                left_rotate(tree, x_parent);
                w = x_parent->right;
            }
            if (is_black(w->left) && is_black(w->right)) {
                // Case 2
                w->color = RED;
                x = x_parent;
                x_parent = x->parent;
            } else {
                if (is_black(w->right)) {
                    // Case 3
                    w->left->color = BLACK;
                    w->color = RED;
                    right_rotate(tree, w);
                    w = x_parent->right;
                }
                // Case 4
                w->color = x_parent->color;
                x_parent->color = BLACK;
                if (w->right != NULL) w->right->color = BLACK;
                left_rotate(tree, x_parent);
                x = tree->root;
                x_parent = x->parent;
            }
        } else {
            // Same as "then" clause with "right" and "left" exchanged.
            Node *w = x_parent->left;
            if (w->color == RED) {
                // Case 1
                w->color = BLACK;
                x_parent->color = RED;
                right_rotate(tree, x_parent);
                w = x_parent->left;
            }
            if (is_black(w->right) && is_black(w->left)) {
                // Case 2
                w->color = RED;
                x = x_parent;
                x_parent = x->parent;
            } else {
                if (is_black(w->left)) {
                    // Case 3
                    w->right->color = BLACK;
                    w->color = RED;
                    left_rotate(tree, w);
                    w = x_parent->left;
                }
                // Case 4
                w->color = x_parent->color;
                x_parent->color = BLACK;
                if (w->left != NULL) w->left->color = BLACK;
                right_rotate(tree, x_parent);
                x = tree->root;
                x_parent = x->parent;
            }
        }
    }
    if (x != NULL) x->color = BLACK;
}

static void tree_remove(Tree *tree, Key key) {
    Node *z = find_node(tree, key);
    if (z == NULL) return;

    // y is the node to be unlinked from the tree.
    Node *y = z->left == NULL || z->right == NULL ? z : successor(z);
    // x is the child of y which might replace y in the tree; it may be null.
    Node *x = y->left != NULL ? y->left : y->right;
    Node *x_parent = y->parent;
    if (x != NULL) x->parent = y->parent;
    if (y->parent == NULL) {
        tree->root = x;
    } else if (y == y->parent->left) {
        y->parent->left = x;
    } else {
        y->parent->right = x;
    }

    if (y != z) {
        if (y->color == BLACK) remove_fixup(tree, x, x_parent);
        y->parent = z->parent;
        y->color = z->color;
        y->left = z->left;
        y->right = z->right;
        if (z->left != NULL) z->left->parent = y;
        if (z->right != NULL) z->right->parent = y;
        if (z->parent != NULL) {
            if (z->parent->left == z) {
                z->parent->left = y;
            } else {
                z->parent->right = y;
            }
        } else {
            tree->root = y;
        }
    } else if (y->color == BLACK) {
        remove_fixup(tree, x, x_parent);
    }
    free(z);
}

// --- the detector -------------------------------------------------------------

// Where the two aircraft come within the proximity radius of each other
// during the frame, in `at`, if they do.
static bool find_intersection(const Motion *one, const Motion *other, Vector3D *at) {
    Vector3D init1 = one->pos_one;
    Vector3D init2 = other->pos_one;
    Vector3D vec1 = v3_minus(one->pos_two, one->pos_one);
    Vector3D vec2 = v3_minus(other->pos_two, other->pos_one);
    double radius = PROXIMITY_RADIUS;

    // The two points move along their segments at constant speed; look for
    // the times v at which their distance is the radius, solving
    // 0 = c + bv + av^2.
    double a = v3_squared_magnitude(v3_minus(vec2, vec1));
    if (a != 0.0) {
        double b = 2.0 * v3_dot(v3_minus(init1, init2), v3_minus(vec1, vec2));
        double c = -radius * radius + v3_squared_magnitude(v3_minus(init2, init1));
        double discr = b * b - 4.0 * a * c;
        if (discr < 0.0) return false;

        double v1 = (-b - sqrt(discr)) / (2.0 * a);
        double v2 = (-b + sqrt(discr)) / (2.0 * a);

        if (v1 <= v2 && ((v1 <= 1.0 && 1.0 <= v2) || (v1 <= 0.0 && 0.0 <= v2) ||
                         (0.0 <= v1 && v2 <= 1.0))) {
            // A collision that started before this frame is reported at its
            // start, and one that started during it at that moment.
            double v = v1 <= 0.0 ? 0.0 : v1;
            Vector3D result1 = v3_plus(init1, v3_times(vec1, v));
            Vector3D result2 = v3_plus(init2, v3_times(vec2, v));
            Vector3D result = v3_times(v3_plus(result1, result2), 0.5);
            if (result.x >= MIN_X && result.x <= MAX_X && result.y >= MIN_Y &&
                result.y <= MAX_Y && result.z >= MIN_Z && result.z <= MAX_Z) {
                *at = result;
                return true;
            }
        }
        return false;
    }

    // The planes keep the same distance all the time: take it at the start.
    double dist = v3_magnitude(v3_minus(init2, init1));
    if (dist <= radius) {
        *at = v3_times(v3_plus(init1, init2), 0.5);
        return true;
    }
    return false;
}

static const Vector2D horizontal = {GOOD_VOXEL_SIZE, 0.0};
static const Vector2D vertical = {0.0, GOOD_VOXEL_SIZE};

static bool is_in_voxel(Vector2D voxel, const Motion *motion) {
    if (voxel.x > MAX_X || voxel.x < MIN_X || voxel.y > MAX_Y || voxel.y < MIN_Y) return false;

    Vector3D init = motion->pos_one;
    Vector3D fin = motion->pos_two;

    double v_s = GOOD_VOXEL_SIZE;
    double r = PROXIMITY_RADIUS / 2.0;

    double v_x = voxel.x;
    double x0 = init.x;
    double xv = fin.x - init.x;

    double v_y = voxel.y;
    double y0 = init.y;
    double yv = fin.y - init.y;

    double low_x = (v_x - r - x0) / xv;
    double high_x = (v_x + v_s + r - x0) / xv;
    if (xv < 0.0) {
        double tmp = low_x;
        low_x = high_x;
        high_x = tmp;
    }

    double low_y = (v_y - r - y0) / yv;
    double high_y = (v_y + v_s + r - y0) / yv;
    if (yv < 0.0) {
        double tmp = low_y;
        low_y = high_y;
        high_y = tmp;
    }

    return ((xv == 0.0 && v_x <= x0 + r && x0 - r <= v_x + v_s) /* no motion in x */
            || (low_x <= 1.0 && 1.0 <= high_x) || (low_x <= 0.0 && 0.0 <= high_x) ||
            (0.0 <= low_x && high_x <= 1.0)) &&
           ((yv == 0.0 && v_y <= y0 + r && y0 - r <= v_y + v_s) /* no motion in y */
            || ((low_y <= 1.0 && 1.0 <= high_y) || (low_y <= 0.0 && 0.0 <= high_y) ||
                (0.0 <= low_y && high_y <= 1.0))) &&
           (xv == 0.0 || yv == 0.0 || /* no motion in x or y or both */
            (low_y <= high_x && high_x <= high_y) || (low_y <= low_x && low_x <= high_y) ||
            (low_x <= low_y && high_y <= high_x));
}

static void put_into_map(Tree *voxel_map, Vector2D voxel, const Motion *motion) {
    Value *motions = tree_get(voxel_map, (Key){.voxel = voxel});
    if (motions == NULL) {
        Motions *array = calloc(1, sizeof *array);
        Motions_append(array, *motion);
        tree_put(voxel_map, (Key){.voxel = voxel}, (Value){.motions = array}, NULL);
    } else {
        Motions_append(motions->motions, *motion);
    }
}

static void recurse(Tree *voxel_map, Tree *seen, Vector2D next_voxel, const Motion *motion) {
    if (!is_in_voxel(next_voxel, motion)) return;
    if (tree_put(seen, (Key){.voxel = next_voxel}, (Value){.flag = true}, NULL)) return;
    put_into_map(voxel_map, next_voxel, motion);

    recurse(voxel_map, seen, v2_minus(next_voxel, horizontal), motion);
    recurse(voxel_map, seen, v2_plus(next_voxel, horizontal), motion);
    recurse(voxel_map, seen, v2_minus(next_voxel, vertical), motion);
    recurse(voxel_map, seen, v2_plus(next_voxel, vertical), motion);
    recurse(voxel_map, seen, v2_minus(v2_minus(next_voxel, horizontal), vertical), motion);
    recurse(voxel_map, seen, v2_plus(v2_minus(next_voxel, horizontal), vertical), motion);
    recurse(voxel_map, seen, v2_minus(v2_plus(next_voxel, horizontal), vertical), motion);
    recurse(voxel_map, seen, v2_plus(v2_plus(next_voxel, horizontal), vertical), motion);
}

static Vector2D voxel_hash(Vector3D position) {
    int32_t x_div = (int32_t)(position.x / GOOD_VOXEL_SIZE);
    int32_t y_div = (int32_t)(position.y / GOOD_VOXEL_SIZE);
    double x = GOOD_VOXEL_SIZE * x_div;
    double y = GOOD_VOXEL_SIZE * y_div;
    if (position.x < 0) x -= GOOD_VOXEL_SIZE;
    if (position.y < 0) y -= GOOD_VOXEL_SIZE;
    return (Vector2D){x, y};
}

static void draw_motion_on_voxel_map(Tree *voxel_map, const Motion *motion) {
    Tree seen = {NULL, compare_voxels};
    recurse(voxel_map, &seen, voxel_hash(motion->pos_one), motion);
    tree_free(&seen);
}

// The voxels that more than one aircraft passes through, each with the
// motions that do.
static MotionSets reduce_collision_set(Motions *motions) {
    Tree voxel_map = {NULL, compare_voxels};
    for (size_t i = 0; i < motions->size; i++) draw_motion_on_voxel_map(&voxel_map, &motions->items[i]);

    MotionSets result = {0};
    if (voxel_map.root != NULL) {
        for (Node *node = tree_minimum(voxel_map.root); node != NULL; node = successor(node)) {
            Motions *set = node->value.motions;
            if (set->size > 1) {
                MotionSets_append(&result, set);
            } else {
                free(set->items);
                free(set);
            }
        }
    }
    tree_free(&voxel_map);
    return result;
}

typedef struct {
    Tree state;
} CollisionDetector;

static Collisions handle_new_frame(CollisionDetector *detector, Frame *frame) {
    Motions motions = {0};
    Tree seen = {NULL, compare_callsigns};

    for (size_t i = 0; i < frame->size; i++) {
        Aircraft *aircraft = &frame->items[i];
        Key key = {.callsign = aircraft->callsign};
        Value old;
        bool had = tree_put(&detector->state, key, (Value){.position = aircraft->position}, &old);
        Vector3D new_position = aircraft->position;
        tree_put(&seen, key, (Value){.flag = true}, NULL);
        // Treat newly introduced aircraft as if they were stationary.
        Vector3D old_position = had ? old.position : new_position;
        Motions_append(&motions, (Motion){aircraft->callsign, old_position, new_position});
    }

    CallSigns to_remove = {0};
    if (detector->state.root != NULL) {
        for (Node *node = tree_minimum(detector->state.root); node != NULL; node = successor(node)) {
            Value *was_seen = tree_get(&seen, node->key);
            if (was_seen == NULL || !was_seen->flag) CallSigns_append(&to_remove, node->key.callsign);
        }
    }
    for (size_t i = 0; i < to_remove.size; i++) {
        tree_remove(&detector->state, (Key){.callsign = to_remove.items[i]});
    }

    MotionSets all_reduced = reduce_collision_set(&motions);
    Collisions collisions = {0};
    for (size_t k = 0; k < all_reduced.size; k++) {
        Motions *reduced = all_reduced.items[k];
        for (size_t i = 0; i < reduced->size; i++) {
            Motion *motion1 = &reduced->items[i];
            for (size_t j = i + 1; j < reduced->size; j++) {
                Motion *motion2 = &reduced->items[j];
                Vector3D collision;
                if (find_intersection(motion1, motion2, &collision)) {
                    Collisions_append(&collisions,
                                      (Collision){motion1->callsign, motion2->callsign, collision});
                }
            }
        }
        free(reduced->items);
        free(reduced);
    }
    free(all_reduced.items);
    free(to_remove.items);
    tree_free(&seen);
    free(motions.items);
    return collisions;
}

// --- the simulator ------------------------------------------------------------

static Frame simulate(const CallSigns *aircraft, double time) {
    Frame frame = {0};
    for (size_t i = 0; i < aircraft->size; i += 2) {
        Frame_append(&frame, (Aircraft){aircraft->items[i],
                                        {time, cos(time) * 2 + (double)i * 3, 10}});
        Frame_append(&frame, (Aircraft){aircraft->items[i + 1],
                                        {time, sin(time) * 2 + (double)i * 3, 10}});
    }
    return frame;
}

static size_t benchmark(int32_t num_aircrafts) {
    int32_t num_frames = 200;
    CallSigns aircraft = {0};
    for (int32_t i = 0; i < num_aircrafts; i++) CallSigns_append(&aircraft, i);
    CollisionDetector detector = {{NULL, compare_callsigns}};
    size_t actual_collisions = 0;

    for (int32_t i = 0; i < num_frames; i++) {
        double time = i / 10.0;
        Frame frame = simulate(&aircraft, time);
        Collisions collisions = handle_new_frame(&detector, &frame);
        actual_collisions += collisions.size;
        free(collisions.items);
        free(frame.items);
    }
    tree_free(&detector.state);
    free(aircraft.items);
    return actual_collisions;
}

// AWFY's expected count for its sizes, or -1 where it has none.
static long expected_collisions(int32_t num_aircrafts) {
    switch (num_aircrafts) {
    case 1000: return 14484;
    case 500: return 14484;
    case 250: return 10830;
    case 200: return 8655;
    case 100: return 4305;
    case 10: return 390;
    case 2: return 42;
    default: return -1;
    }
}

int main(int argc, char **argv) {
    char *end;
    long num_aircrafts = argc > 1 ? strtol(argv[1], &end, 10) : 0;
    if (num_aircrafts <= 0 || num_aircrafts % 2 != 0 || num_aircrafts > INT32_MAX || *end != '\0') {
        fprintf(stderr, "usage: cd EVEN-NUMBER-OF-AIRCRAFT\n");
        return 2;
    }
    size_t collisions = benchmark(num_aircrafts);
    long expected = expected_collisions(num_aircrafts);
    printf("%zu collisions\n", collisions);
    if (expected < 0) {
        printf("no count to check against\n");
    } else if ((long)collisions == expected) {
        printf("as expected\n");
    } else {
        printf("expected %ld\n", expected);
        return 1;
    }
    return 0;
}
