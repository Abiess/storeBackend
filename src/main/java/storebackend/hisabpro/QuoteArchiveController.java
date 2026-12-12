package storebackend.hisabpro;

import java.io.*;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.*;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import storebackend.entity.User;
import storebackend.service.MinioService;

@RestController
@RequestMapping("/api/hisabpro/quotes")
public class QuoteArchiveController {
    private static final int LIMIT = 5 * 1024 * 1024;
    private final QuoteArchiveRepository quotes;
    private final MinioService storage;

    QuoteArchiveController(QuoteArchiveRepository quotes, MinioService storage) {
        this.quotes = quotes;
        this.storage = storage;
    }

    record Summary(UUID id, Instant createdAt, String customer, long cents) {
        Summary(ArchivedQuote q) {
            this(q.id, q.createdAt, q.customer, q.cents);
        }
    }

    private Long owner(User user) {
        if (user == null || user.getId() == null) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        }
        return user.getId();
    }

    @GetMapping
    List<Summary> list(@AuthenticationPrincipal User user, @RequestParam(defaultValue = "0") int page) {
        Long ownerId = owner(user);
        if (page < 0) throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        return quotes.findByOwnerIdOrderByCreatedAtDesc(ownerId, PageRequest.of(page, 40))
                .stream().map(Summary::new).toList();
    }

    @PostMapping(consumes = MediaType.APPLICATION_PDF_VALUE)
    @ResponseStatus(HttpStatus.CREATED)
    Summary upload(@AuthenticationPrincipal User user, @RequestParam String customer,
                   @RequestParam long cents, InputStream input) throws IOException {
        Long ownerId = owner(user);
        if (customer.isBlank() || customer.length() > 80 || cents < 0)
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        byte[] bytes = input.readNBytes(LIMIT + 1);
        if (bytes.length > LIMIT) throw new ResponseStatusException(HttpStatus.PAYLOAD_TOO_LARGE);
        if (bytes.length < 5 || bytes[0] != '%' || bytes[1] != 'P' || bytes[2] != 'D'
                || bytes[3] != 'F' || bytes[4] != '-')
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        ArchivedQuote quote = new ArchivedQuote(ownerId, customer.strip(), cents);
        storage.uploadToPrivateBucket(new ByteArrayInputStream(bytes), bytes.length,
                MediaType.APPLICATION_PDF_VALUE, quote.key());
        try {
            return new Summary(quotes.saveAndFlush(quote));
        } catch (RuntimeException failure) {
            try {
                storage.deleteFileFromPrivateBucket(quote.key());
            } catch (RuntimeException cleanup) {
                failure.addSuppressed(cleanup);
            }
            throw failure;
        }
    }

    @GetMapping("/{id}")
    ResponseEntity<byte[]> download(@AuthenticationPrincipal User user, @PathVariable UUID id) throws IOException {
        ArchivedQuote quote = quotes.findByOwnerIdAndId(owner(user), id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        try (InputStream stream = storage.getFileFromPrivateBucket(quote.key())) {
            return ResponseEntity.ok().cacheControl(CacheControl.noStore())
                    .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=devis-" + id + ".pdf")
                    .contentType(MediaType.APPLICATION_PDF).body(stream.readNBytes(LIMIT));
        }
    }
}
