-- ============================================================================
-- ZelaCidade — 0008_video_attachments_storage.sql
-- Habilita upload seguro de vídeos curtos (MP4/WebM/MOV até 25 MB) em anexos
-- ============================================================================

UPDATE storage.buckets
SET
  file_size_limit = 26214400,
  allowed_mime_types = ARRAY[
    'image/jpeg',
    'image/png',
    'image/webp',
    'video/mp4',
    'video/webm',
    'video/quicktime'
  ]
WHERE id = 'occurrence-attachments';
