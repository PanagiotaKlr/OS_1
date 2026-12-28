#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <semaphore.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <time.h>

#define MAX_PORTS 64

int M = 3;     // thures fortishs
int N = 10;    // oxhmata

typedef struct {
    sem_t free_slots;
    sem_t mutex;
    int occupied[MAX_PORTS];
    int total_charges;
    int active_vehicles;
} shared_data;

void vehicle(shared_data *s, int id) {
    int k;

    // diaforetiko tuxaio seed gia kathe oxhma
    srand(time(NULL) ^ getpid());    

    // 1
    printf("Όχημα %d: έφτασε\n", id);

    sem_wait(&s->free_slots);    // perimenei eleutherh thura

    // 2 desmeush thuras kai plhrwmh
    sem_wait(&s->mutex);    // amoivaios apokleismos

    // psaxnw thn prwth eleutherh
    for (k = 0; k < M; k++) {
        if (s->occupied[k] == 0)
            break;
    }
    s->occupied[k] = 1;
    s->active_vehicles++;
    printf("Όχημα %d: φορτίζει στη θύρα %d\n", id, k);

    sem_post(&s->mutex);

    // ginontai ektos to mutex gia na mporoun na ginoun paralhla gia polla oxhmata
    int t = rand() % 4 + 1;    // random xronos fortishs 1-4 sec
    sleep(t);                  // fortish kai plhromh

    // 3 apodesmeush kshpnima kai katagrafh oloklhrwshs
    sem_wait(&s->mutex); // kleidwma

    s->occupied[k] = 0;
    s->active_vehicles--;
    s->total_charges++;
    printf("Όχημα %d: τελείωσε σε %d sec, ελευθέρωσε τη θύρα %d\n", id, t, k);

    sem_post(&s->mutex);
    sem_post(&s->free_slots);    // ksupnaei opoion perimenei
}

int main(int argc, char *argv[]) {
    int i;

    // an dwthoun times sta orismata den mpainoun oi default
    if (argc > 1) {
        M = atoi(argv[1]);
    }
    if (argc > 2) {
        N = atoi(argv[2]);
    }
    // an den stekoun oi thures kai ta oxhmata termatizei
    if (M <= 0 || M > MAX_PORTS || N <= 0) {
        printf("Χρήση: %s [M από 1 έως %d] [N > 0]\n", argv[0], MAX_PORTS);
        return 1;
    }

    setvbuf(stdout, NULL, _IOLBF, 0);    // gia na mhn ksanatupwnei h fork

    // desmeuei mnhmh
    // read write dikaiwma
    // MAP_SHARED oi allages enos fainontai se olous
    // MAP_ANONYMOUS h mnhmh den sundeeetai me arxeio arxikopoieitai automata me 0
    shared_data *s = mmap(NULL, sizeof(shared_data), PROT_READ | PROT_WRITE,
                          MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    if (s == MAP_FAILED) {
        perror("mmap");
        return 1;
    }

    // dieuthinsh/ 1-> oi shmaforoi xrhsimopoiountai 
    // apo diaforetikes diergasies/ arxikh timh 
    //sem_init(&s->free_slots, 1, M);
    //sem_init(&s->mutex, 1, 1);
    // evala extra elegxo giati ta macos den uposthrizoun posix unnamed shmaforous alla hthela na to dokimasw
    if (sem_init(&s->free_slots, 1, M) == -1 ||
        sem_init(&s->mutex, 1, 1) == -1) {
        perror("sem_init");
        munmap(s, sizeof(shared_data));
        return 1;
    }

    // fork (oxhmata)
    for (i = 0; i < N; i++) {
        pid_t pid = fork();
        // an den dhmiourghthei
        if (pid < 0) {
            perror("fork");
            return 1;
        }
        // kathe fork/paidi kalei thn vehicle kai otan oloklhrethei
        // kanei exit gia na mhn sunexizei sto vrogxo kai dhmiourgei kai auto fork
        if (pid == 0) {
            vehicle(s, i);
            return 0;
        }
    }

    // o goneas perimetei mexri na teleiwsoun ola ta paidia
    // null-> den mas noiazei pio paidi mas noiazei to sunolo
    for (i = 0; i < N; i++){
        wait(NULL);
    }

    printf("Συνολικές φορτίσεις: %d\n", s->total_charges);
    printf("Ενεργά οχήματα: %d\n", s->active_vehicles);

    sem_destroy(&s->free_slots);
    sem_destroy(&s->mutex);
    munmap(s, sizeof(shared_data));

    return 0;
}