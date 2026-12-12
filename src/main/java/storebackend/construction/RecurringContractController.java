package storebackend.construction;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import lombok.RequiredArgsConstructor;
import org.springframework.http.*;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import storebackend.entity.User;

import java.io.IOException;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;

@RestController
@RequestMapping("/api/construction/recurring-contracts")
@RequiredArgsConstructor
@Transactional
public class RecurringContractController {
    private static final int LIMIT = 5 * 1024 * 1024;
    private final RecurringContractRepository contracts;
    private final RecurringContractDocumentRepository documents;
    private final ConstructionAttachmentStorage storage;

    public record Input(
        @NotBlank @Size(max=200) String title,
        @NotBlank @Size(max=200) String provider,
        @NotNull @Pattern(regexp="insurance|internet|utilities|bank|other") String category,
        @NotNull @Pattern(regexp="EUR|MAD") String currency,
        @NotNull @DecimalMin("0.01") @Digits(integer=17, fraction=2) BigDecimal amount,
        @NotNull @Min(1) @Max(12) Integer intervalMonths,
        @NotNull LocalDate firstDue, LocalDate startsOn, LocalDate endsOn, LocalDate cancelBy,
        @Size(max=100) String reference, @Size(max=100) String renewal
    ) {}
    public record View(Long id, String title, String provider, String category, String currency,
        String amountDecimal, int intervalMonths, LocalDate firstDue, LocalDate startsOn,
        LocalDate endsOn, LocalDate cancelBy, String reference, String renewal) {}
    public record FileView(Long id, String name, String mediaType) {}

    private Long owner(User user) {
        if (user == null) throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        return user.getId();
    }

    private RecurringContract owned(User user, Long id) {
        return contracts.findByIdAndOwner_Id(id, owner(user))
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    }

    private RecurringContractDocument document(Long contractId, Long id) {
        return documents.findByIdAndContract_Id(id, contractId)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    }

    private View view(RecurringContract c) {
        return new View(c.getId(), c.getTitle(), c.getProvider(), c.getCategory(), c.getCurrency(),
            c.getAmount().toPlainString(), c.getIntervalMonths(), c.getFirstDue(), c.getStartsOn(),
            c.getEndsOn(), c.getCancelBy(), c.getReference(), c.getRenewal());
    }

    private void apply(RecurringContract c, Input i) {
        if (!List.of(1, 3, 6, 12).contains(i.intervalMonths())
            || (i.startsOn() != null && i.firstDue().isBefore(i.startsOn()))
            || (i.endsOn() != null && (i.firstDue().isAfter(i.endsOn())
                || (i.cancelBy() != null && i.cancelBy().isAfter(i.endsOn()))))) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid contract schedule");
        }
        c.setTitle(i.title().strip()); c.setProvider(i.provider().strip()); c.setCategory(i.category());
        c.setCurrency(i.currency()); c.setAmount(i.amount()); c.setIntervalMonths(i.intervalMonths());
        c.setFirstDue(i.firstDue()); c.setStartsOn(i.startsOn()); c.setEndsOn(i.endsOn());
        c.setCancelBy(i.cancelBy()); c.setReference(i.reference()); c.setRenewal(i.renewal());
    }

    @GetMapping
    public List<View> list(@AuthenticationPrincipal User user) {
        return contracts.findByOwner_IdOrderByIdDesc(owner(user)).stream().map(this::view).toList();
    }

    @PostMapping @ResponseStatus(HttpStatus.CREATED)
    public View create(@AuthenticationPrincipal User user, @Valid @RequestBody Input input) {
        owner(user);
        var c = new RecurringContract(); c.setOwner(user); apply(c, input);
        return view(contracts.save(c));
    }

    @PutMapping("/{id}")
    public View update(@AuthenticationPrincipal User user, @PathVariable Long id, @Valid @RequestBody Input input) {
        var c = owned(user, id); apply(c, input); return view(c);
    }

    @DeleteMapping("/{id}") @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal User user, @PathVariable Long id) {
        var c = owned(user, id);
        // Keep documents safe; remove them explicitly before removing a contract.
        if (!documents.findByContract_IdOrderByIdDesc(id).isEmpty())
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Remove documents first");
        contracts.delete(c);
    }

    @GetMapping("/{id}/documents")
    public List<FileView> files(@AuthenticationPrincipal User user, @PathVariable Long id) {
        owned(user, id);
        return documents.findByContract_IdOrderByIdDesc(id).stream()
            .map(d -> new FileView(d.getId(), d.getName(), d.getMediaType())).toList();
    }

    @PostMapping(path="/{id}/documents", consumes=MediaType.APPLICATION_OCTET_STREAM_VALUE)
    @ResponseStatus(HttpStatus.CREATED)
    public void attach(@AuthenticationPrincipal User user, @PathVariable Long id,
        @RequestParam String name, HttpServletRequest request) throws IOException {
        var c = owned(user, id);
        String filename = name.strip();
        if (filename.isEmpty() || filename.length() > 200 ||
            filename.chars().anyMatch(x -> Character.isISOControl(x) || x == '/' || x == 92))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid document name");
        if (request.getContentLengthLong() > LIMIT)
            throw new ResponseStatusException(HttpStatus.PAYLOAD_TOO_LARGE);
        byte[] bytes = request.getInputStream().readNBytes(LIMIT + 1);
        if (bytes.length > LIMIT) throw new ResponseStatusException(HttpStatus.PAYLOAD_TOO_LARGE);
        var d = new RecurringContractDocument();
        d.setContract(c); d.setName(filename);
        d.setMediaType(ConstructionController.attachmentMediaType(bytes));
        d.setObjectKey(storage.upload(bytes, d.getMediaType()));
        documents.save(d);
    }

    @GetMapping("/{id}/documents/{fileId}")
    public ResponseEntity<byte[]> download(@AuthenticationPrincipal User user,
        @PathVariable Long id, @PathVariable Long fileId) {
        owned(user, id);
        var d = document(id, fileId);
        return ResponseEntity.ok().cacheControl(CacheControl.noStore())
            .contentType(MediaType.parseMediaType(d.getMediaType()))
            .header("X-Content-Type-Options", "nosniff")
            .headers(h -> h.setContentDisposition(
                ContentDisposition.attachment().filename(d.getName(), StandardCharsets.UTF_8).build()))
            .body(storage.readObject(d.getObjectKey()));
    }

    @DeleteMapping("/{id}/documents/{fileId}") @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteFile(@AuthenticationPrincipal User user, @PathVariable Long id, @PathVariable Long fileId) {
        owned(user, id);
        var d = document(id, fileId); documents.delete(d); storage.deleteAfterCommit(d.getObjectKey());
    }
}
