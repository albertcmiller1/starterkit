aws cognito-idp admin-set-user-password \
    --user-pool-id $(aws cloudformation describe-stacks --stack-name dev-yertle-backend-cognito --region us-east-1 --query 'Stacks[0].Outputs[?OutputKey==`UserPoolId`].OutputValue' --output text) \
    --username admin@example.com \
    --password 'Test123!' \
    --permanent \
    --region us-east-1