
-- name: CommitMultiPartUpload :exec
update upload_config.blob_upload_attempts set upload_state='committed' where upload_type='multiUpload' and storage_key= sqlc.arg(storage_key)::uuid and upload_state='pending';