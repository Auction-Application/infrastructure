package main

import (
	"context"
	"encoding/json"
	"fmt"
	"net/url"
	"time"

	"multi-part-completion/internal/database/fileblob"

	"github.com/aws/aws-lambda-go/events"
	"github.com/aws/aws-lambda-go/lambda"
	"github.com/aws/aws-secretsmanager-caching-go/v2/secretcache"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
)

// todo manage secretCache when secret expires in the middle of running application
var (
	// todo handle error return of secretcache.New()
	secretCache, _ = secretcache.New()
	// todo make secretName dynamic, maybe from environment variable
	secretName = "rds!db-7228d609-85d4-48d8-87e4-c6cf8ad38285"
)

var dbConn *pgx.Conn

func init() {
	secretValue, err := secretCache.GetSecretString(secretName)
	if err != nil {
		panic(fmt.Sprintf("cannot get secretValue %v", err))
	}
	fmt.Println(secretValue)

	var storedSecret storedSecret

	err = json.Unmarshal([]byte(secretValue), &storedSecret)
	if err != nil {
		panic(fmt.Sprintf("cannot unmarshal json %v", err))
	}
	dbConn, err = CreateDBConnection(storedSecret)
	if err != nil {
		panic(fmt.Sprintf("cannot connect to db %v", err))
	}
}

func main() {
	lambda.Start(PollMultiPartCompletionEvent)
}

type storedSecret struct {
	Username string
	Password string
}

func PollMultiPartCompletionEvent(ctx context.Context, event events.SQSEvent) (map[string]any, error) {
	batchItemFailures := []map[string]any{}
	eventJson, err := json.Marshal(event)
	if err != nil {
		return nil, err
	}
	fmt.Println(string(eventJson))
	// fmt.Println(event.Records)

	for _, record := range event.Records {
		messageId := processMessage(record)
		if messageId != "" {
			batchItemFailures = append(batchItemFailures, map[string]any{
				"itemIdentifier": messageId,
			})
		}
	}
	fmt.Println("done")
	sqsBatchResponse := map[string]any{
		"batchItemFailures": batchItemFailures,
	}
	fmt.Printf("%+v\n", sqsBatchResponse)
	return sqsBatchResponse, nil
}

func processMessage(record events.SQSMessage) string {
	var s3Event events.S3Event
	err := json.Unmarshal([]byte(record.Body), &s3Event)
	if err != nil {
		return record.MessageId
	}

	for _, s3Record := range s3Event.Records {
		fmt.Println(s3Record.S3.Object.Key)
		objectKeyUUID := uuid.MustParse(s3Record.S3.Object.Key)
		err = fileblob.New(dbConn).CommitMultiPartUpload(context.TODO(), objectKeyUUID)
		if err != nil {
			return record.MessageId
		}
	}

	return ""
}

func CreateDBConnection(secret storedSecret) (*pgx.Conn, error) {
	// todo make database connection url dynamic, maybe from environment variable
	databaseUrl := fmt.Sprintf("postgres://%s:%s@file-uploader-db.cd8cmm6ks70a.ap-south-1.rds.amazonaws.com:5432/file_uploader_db?sslmode=require", secret.Username, url.QueryEscape(secret.Password))
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	conn, err := pgx.Connect(ctx, databaseUrl)
	if err != nil {
		return nil, err
	}

	return conn, nil
}
