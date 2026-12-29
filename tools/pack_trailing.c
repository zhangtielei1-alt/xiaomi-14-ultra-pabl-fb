#define _GNU_SOURCE
#include "common.h"
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

int main(int argc, char **argv) {
    if (argc != 4) {
        fprintf(stderr, "Usage: %s <pabl_front.img> <stock_boot.img> <out_boot.img>\n", argv[0]);
        return 2;
    }
    int ffd = open(argv[1], O_RDONLY);
    if (ffd < 0) { perror("open front"); return 1; }
    struct stat fst;
    if (fstat(ffd, &fst) != 0 || fst.st_size <= 0) { perror("fstat front"); return 1; }
    uint8_t *fbuf = malloc((size_t)fst.st_size);
    if (!fbuf || read(ffd, fbuf, (size_t)fst.st_size) != fst.st_size) { fprintf(stderr, "read front failed\n"); return 1; }
    close(ffd);

    int sfd = open(argv[2], O_RDONLY);
    if (sfd < 0) { perror("open stock"); return 1; }
    struct stat sst;
    if (fstat(sfd, &sst) != 0 || sst.st_size <= 0) { perror("fstat stock"); return 1; }

    int ofd = open(argv[3], O_RDWR | O_CREAT | O_TRUNC, 0644);
    if (ofd < 0) { perror("create out"); return 1; }
    if (ftruncate(ofd, sst.st_size) != 0) { perror("ftruncate out"); return 1; }

    char err[512] = {0};
    uint8_t recon_sha[32];
    if (pabl_pack_lossless_trailing_boot(fbuf, (size_t)fst.st_size, sfd, ofd, NULL, recon_sha, err, sizeof(err)) != 0) {
        fprintf(stderr, "PACK FAILED: %s\n", err);
        return 1;
    }
    close(ofd); close(sfd);

    int pfd = open(argv[3], O_RDONLY);
    if (pfd < 0) { perror("open packed"); return 1; }
    char recon_path[] = "/tmp/k80pro_trailing_recon.img";
    int rfd = open(recon_path, O_RDWR | O_CREAT | O_TRUNC, 0600);
    if (rfd < 0) { perror("create recon"); return 1; }
    if (ftruncate(rfd, sst.st_size) != 0) { perror("ftruncate recon"); return 1; }
    uint8_t recon_file_sha[32];
    if (pabl_reconstruct_stock_boot_fd(pfd, rfd, recon_file_sha, err, sizeof(err)) != 0) {
        fprintf(stderr, "RECON FAILED: %s\n", err);
        return 1;
    }
    close(rfd); close(pfd);
    uint8_t stock_sha[32];
    int sfd2 = open(argv[2], O_RDONLY);
    if (pabl_sha256_fd(sfd2, 0, (uint64_t)sst.st_size, stock_sha) != 0) { fprintf(stderr, "sha stock failed\n"); return 1; }
    close(sfd2);
    int ok = (memcmp(stock_sha, recon_sha, 32) == 0 && memcmp(stock_sha, recon_file_sha, 32) == 0);
    char hex[65]; pabl_sha256_hex(stock_sha, hex);
    printf("packed_size=%lld stock_sha256=%s roundtrip=%s\n", (long long)sst.st_size, hex, ok ? "EXACT" : "MISMATCH");
    unlink(recon_path);
    free(fbuf);
    return ok ? 0 : 1;
}
