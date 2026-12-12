package storebackend.construction;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.web.server.ResponseStatusException;
import storebackend.service.MinioService;

@Service
@RequiredArgsConstructor
@Slf4j
public class ConstructionAttachmentStorage {
 private final MinioService minio;

 public String upload(byte[] bytes, String mediaType) {
  String key = "hisabdar/attachments/" + UUID.randomUUID();
  try {
   minio.uploadToPrivateBucket(new ByteArrayInputStream(bytes), bytes.length, mediaType, key);
  } catch (RuntimeException error) {
   throw unavailable(error);
  }
  if (TransactionSynchronizationManager.isSynchronizationActive()) {
   TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
    @Override public void afterCompletion(int status) {
     if (status != STATUS_COMMITTED) removeQuietly(key);
    }
   });
  }
  return key;
 }

 public byte[] read(ConstructionAttachment file) {
  if (file.getObjectKey() == null) {
   byte[] legacy = file.getContent();
   if (legacy == null) throw new ResponseStatusException(HttpStatus.NOT_FOUND);
   // A previous deployment stored the bytes in PostgreSQL. Move them when read.
   file.setObjectKey(upload(legacy, file.getMediaType()));
   file.setContent(new byte[0]);
   return legacy;
  }
  return readObject(file.getObjectKey());
 }

 byte[] readObject(String key) {
  try (var stream = minio.getFileFromPrivateBucket(key)) {
   byte[] bytes = stream.readNBytes(5 * 1024 * 1024 + 1);
   if (bytes.length > 5 * 1024 * 1024) throw new ResponseStatusException(HttpStatus.BAD_GATEWAY);
   return bytes;
  } catch (IOException | RuntimeException error) {
   if (error instanceof ResponseStatusException response) throw response;
   throw unavailable(error);
  }
 }

 public void deleteAfterCommit(String key) {
  if (key == null) return;
  if (TransactionSynchronizationManager.isSynchronizationActive()) {
   TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
    @Override public void afterCommit() { removeQuietly(key); }
   });
  } else {
   removeQuietly(key);
  }
 }

 private void removeQuietly(String key) {
  try {
   minio.deleteFileFromPrivateBucket(key);
  } catch (RuntimeException error) {
   log.error("Unable to remove HisabDar attachment from private bucket: {}", key, error);
  }
 }

 private ResponseStatusException unavailable(Exception error) {
  return new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Private document storage unavailable", error);
 }
}
