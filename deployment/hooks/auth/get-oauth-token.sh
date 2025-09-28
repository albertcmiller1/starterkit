aws cognito-idp initiate-auth \
    --auth-flow USER_PASSWORD_AUTH \
    --client-id 7b7t88ek405uvr8098e2d554bs \
    --region us-east-1 \
    --auth-parameters 'USERNAME=admin@example.com,PASSWORD=TestPassword123!' \
    --query 'AuthenticationResult.IdToken' \
    --output text


# get user pool id 
# aws cloudformation describe-stacks --stack-name yertle-backend-cognito-dev --region us-east-1 --query 'Stacks[0].Outputs[?OutputKey==`UserPoolId`].OutputValue' --output text 


# what is this? 
# aws cognito-idp describe-user-pool --user-pool-id $USER_POOL_ID --region us-east-1 --query 'UserPool.Policies.PasswordPolicy' --output json