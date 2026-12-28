import json
import os
import boto3

table = boto3.resource('dynamodb').Table(os.environ['DYNAMODB_TABLE'])

def lambda_handler(event, context):
    result = table.update_item(
        Key={
            'id': 'total_visitors'
        },
        UpdateExpression='ADD #count :increment',
        ExpressionAttributeNames={
            '#count': 'count'
        },
        ExpressionAttributeValues={
            ":increment": 1
        },
        ReturnValues='UPDATED_NEW'
    )
    count = int(result['Attributes']['count'])
    return {
        "statusCode": 200,
        "headers": {
            "Content-Type": "application/json",
            "cache-control": "no-cache"
        },
        "body": json.dumps({
            "count": count
        })
    }