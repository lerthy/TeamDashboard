# ============================================================================
# INFRASTRUCTURE PIPELINE
# ============================================================================

resource "aws_codepipeline" "infra_pipeline" {
  name     = "${var.project_name}-infra-pipeline"
  role_arn = aws_iam_role.codepipeline_role.arn

  artifact_store {
    location = aws_s3_bucket.pipeline_artifacts.bucket
    type     = "S3"
  }

  # Stage 1: Source
  stage {
    name = "Source"

    action {
      name             = "Source"
      category        = "Source"
      owner            = "AWS"
      provider        = "CodeStarSourceConnection"
      version         = "1"
      output_artifacts = ["source_output"]

      configuration = {
        ConnectionArn    = var.codestar_connection_arn
        FullRepositoryId = "${var.github_repo_owner}/${var.github_repo_name}"
        BranchName       = var.github_branch
      }
    }
  }

  # Stage 2: Build (Terraform init + security scan)
  stage {
    name = "Build"

    action {
      name             = "InfraBuild"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      input_artifacts  = ["source_output"]
      output_artifacts = ["build_output"]
      version          = "1"

      configuration = {
        ProjectName = aws_codebuild_project.infra_build.name
      }
    }
  }

  # Stage 3: Plan Staging
  stage {
    name = "PlanStaging"

    action {
      name            = "TerraformPlanStaging"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["build_output"]
      output_artifacts = ["plan_staging_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.terraform_plan_staging.name
      }
    }
  }

  # Stage 4: Deploy to Staging
  stage {
    name = "DeployToStaging"

    action {
      name            = "TerraformApplyStaging"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["plan_staging_output"]
      output_artifacts = ["deploy_staging_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.terraform_apply_staging.name
      }
    }
  }

  # Stage 4: Test
  stage {
    name = "Test"

    action {
      name            = "InfrastructureValidation"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["deploy_staging_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.health_check.name
        EnvironmentVariables = jsonencode([
          {
            name  = "HEALTH_CHECK_URL"
            value = var.alb_endpoint_staging
          }
        ])
      }
    }
  }

  # Stage 5: Approval
  stage {
    name = "Approval"

    action {
      name     = "ManualApproval"
      category = "Approval"
      owner    = "AWS"
      provider = "Manual"
      version  = "1"

      configuration = {
        CustomData = "Please review the staging deployment and approve for production deployment."
      }
    }
  }

  # Stage 7: Plan Production
  stage {
    name = "PlanProduction"

    action {
      name            = "TerraformPlanProduction"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["deploy_staging_output"]
      output_artifacts = ["plan_production_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.terraform_plan_production.name
      }
    }
  }

  # Stage 8: Deploy to Production
  stage {
    name = "DeployToProduction"

    action {
      name            = "TerraformApplyProduction"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["plan_production_output"]
      output_artifacts = ["deploy_production_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.terraform_apply_production.name
      }
    }
  }

  # Stage 7: Notify
  stage {
    name = "Notify"

    action {
      name     = "Notify"
      category = "Invoke"
      owner    = "AWS"
      provider = "Lambda"
      version  = "1"

      configuration = {
        FunctionName = aws_lambda_function.pipeline_notifier.function_name
      }
    }
  }

  tags = {
    Name = "${var.project_name}-infra-pipeline"
  }
}

# ============================================================================
# FRONTEND PIPELINE
# ============================================================================

resource "aws_codepipeline" "frontend_pipeline" {
  name     = "${var.project_name}-frontend-pipeline"
  role_arn = aws_iam_role.codepipeline_role.arn

  artifact_store {
    location = aws_s3_bucket.pipeline_artifacts.bucket
    type     = "S3"
  }

  # Stage 1: Source
  stage {
    name = "Source"

    action {
      name             = "Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      output_artifacts = ["source_output"]

      configuration = {
        ConnectionArn    = var.codestar_connection_arn
        FullRepositoryId = "${var.github_repo_owner}/${var.github_repo_name}"
        BranchName       = var.github_branch
      }
    }
  }

  # Stage 2: Build
  stage {
    name = "Build"

    action {
      name             = "FrontendBuild"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      input_artifacts  = ["source_output"]
      output_artifacts = ["build_output"]
      version          = "1"

      configuration = {
        ProjectName = aws_codebuild_project.frontend_build.name
      }
    }
  }

  # Stage 3: Deploy to Staging
  stage {
    name = "DeployToStaging"

    action {
      name            = "DeployStaging"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["build_output"]
      output_artifacts = ["deploy_staging_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.frontend_deploy_staging.name
      }
    }
  }

  # Stage 4: Test
  stage {
    name = "Test"

    action {
      name            = "HealthCheckStaging"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["deploy_staging_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.health_check.name
        EnvironmentVariables = jsonencode([
          {
            name  = "HEALTH_CHECK_URL"
            value = var.cloudfront_distribution_id_staging != "" ? "https://${var.cloudfront_distribution_id_staging}.cloudfront.net" : ""
          }
        ])
      }
    }
  }

  # Stage 5: Approval
  stage {
    name = "Approval"

    action {
      name     = "ManualApproval"
      category = "Approval"
      owner    = "AWS"
      provider = "Manual"
      version  = "1"

      configuration = {
        CustomData = "Please review the staging deployment and approve for production deployment."
      }
    }
  }

  # Stage 6: Deploy to Production
  stage {
    name = "DeployToProduction"

    action {
      name            = "DeployProduction"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["deploy_staging_output"]
      output_artifacts = ["deploy_production_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.frontend_deploy_production.name
      }
    }
  }

  # Stage 7: Notify
  stage {
    name = "Notify"

    action {
      name     = "Notify"
      category = "Invoke"
      owner    = "AWS"
      provider = "Lambda"
      version  = "1"

      configuration = {
        FunctionName = aws_lambda_function.pipeline_notifier.function_name
      }
    }
  }

  tags = {
    Name = "${var.project_name}-frontend-pipeline"
  }
}

# ============================================================================
# BACKEND PIPELINE
# ============================================================================

resource "aws_codepipeline" "backend_pipeline" {
  name     = "${var.project_name}-backend-pipeline"
  role_arn = aws_iam_role.codepipeline_role.arn

  artifact_store {
    location = aws_s3_bucket.pipeline_artifacts.bucket
    type     = "S3"
  }

  # Stage 1: Source
  stage {
    name = "Source"

    action {
      name             = "Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      output_artifacts = ["source_output"]

      configuration = {
        ConnectionArn    = var.codestar_connection_arn
        FullRepositoryId = "${var.github_repo_owner}/${var.github_repo_name}"
        BranchName       = var.github_branch
      }
    }
  }

  # Stage 2: Build
  stage {
    name = "Build"

    action {
      name             = "BackendBuild"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      input_artifacts  = ["source_output"]
      output_artifacts = ["build_output"]
      version          = "1"

      configuration = {
        ProjectName = aws_codebuild_project.backend_build.name
      }
    }
  }

  # Stage 3: Deploy to Staging
  stage {
    name = "DeployToStaging"

    action {
      name            = "DeployStaging"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["build_output"]
      output_artifacts = ["deploy_staging_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.backend_deploy_staging.name
      }
    }
  }

  # Stage 4: Test
  stage {
    name = "Test"

    action {
      name            = "HealthCheckStaging"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["deploy_staging_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.health_check.name
        EnvironmentVariables = jsonencode([
          {
            name  = "HEALTH_CHECK_URL"
            value = var.alb_endpoint_staging
          }
        ])
      }
    }
  }

  # Stage 5: Approval
  stage {
    name = "Approval"

    action {
      name     = "ManualApproval"
      category = "Approval"
      owner    = "AWS"
      provider = "Manual"
      version  = "1"

      configuration = {
        CustomData = "Please review the staging deployment and approve for production deployment."
      }
    }
  }

  # Stage 6: Deploy to Production
  stage {
    name = "DeployToProduction"

    action {
      name            = "DeployProduction"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["build_output"]
      output_artifacts = ["deploy_production_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.backend_deploy_production.name
      }
    }
  }

  # Stage 7: Post-Deploy Validation
  stage {
    name = "PostDeployValidation"

    action {
      name            = "HealthCheckProduction"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      input_artifacts = ["deploy_production_output"]
      version         = "1"

      configuration = {
        ProjectName = aws_codebuild_project.health_check.name
        EnvironmentVariables = jsonencode([
          {
            name  = "HEALTH_CHECK_URL"
            value = var.alb_endpoint_production
          }
        ])
      }
    }
  }

  # Stage 8: Notify
  stage {
    name = "Notify"

    action {
      name     = "Notify"
      category = "Invoke"
      owner    = "AWS"
      provider = "Lambda"
      version  = "1"

      configuration = {
        FunctionName = aws_lambda_function.pipeline_notifier.function_name
      }
    }
  }

  tags = {
    Name = "${var.project_name}-backend-pipeline"
  }
}

# ============================================================================
# LAMBDA FUNCTION FOR PIPELINE NOTIFICATIONS
# ============================================================================

# IAM role for Lambda function
resource "aws_iam_role" "lambda_notifier_role" {
  name = "${var.project_name}-lambda-notifier-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-lambda-notifier-role"
  }
}

resource "aws_iam_role_policy" "lambda_notifier_policy" {
  name = "${var.project_name}-lambda-notifier-policy"
  role = aws_iam_role.lambda_notifier_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${var.aws_region}:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.pipeline_notifications.arn
      },
      {
        Effect = "Allow"
        Action = [
          "codepipeline:GetPipelineExecution",
          "codepipeline:ListPipelineExecutions",
          "codepipeline:PutJobSuccessResult",
          "codepipeline:PutJobFailureResult"
        ]
        Resource = "*"
      }
    ]
  })
}

# Lambda function for pipeline notifications
resource "aws_lambda_function" "pipeline_notifier" {
  filename         = data.archive_file.lambda_notifier.output_path
  function_name    = "${var.project_name}-pipeline-notifier"
  role             = aws_iam_role.lambda_notifier_role.arn
  handler          = "index.handler"
  source_code_hash = data.archive_file.lambda_notifier.output_base64sha256
  runtime          = "python3.11"
  timeout          = 30

  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.pipeline_notifications.arn
    }
  }

  tags = {
    Name = "${var.project_name}-pipeline-notifier"
  }
}

# Lambda function code
data "archive_file" "lambda_notifier" {
  type        = "zip"
  output_path = "${path.module}/lambda_notifier.zip"
  source {
    content = <<-PYTHON
import json
import boto3
import os

sns = boto3.client('sns')
codepipeline = boto3.client('codepipeline')

def handler(event, context):
    """Send SNS notification about pipeline execution status"""
    try:
        # Extract pipeline information from event
        # CodePipeline invokes Lambda with job details
        job_data = event.get('CodePipeline.job', {})
        job_id = job_data.get('id', 'Unknown')
        job_data_details = job_data.get('data', {})
        
        # Get pipeline context
        pipeline_context = job_data_details.get('pipelineContext', {})
        pipeline_name = pipeline_context.get('pipelineName', 'Unknown')
        execution_id = pipeline_context.get('pipelineExecutionId', 'Unknown')
        
        # Get action context
        action_context = job_data_details.get('actionContext', {})
        action_name = action_context.get('actionExecutionId', {}).get('actionExecutionId', 'Unknown')
        stage_name = pipeline_context.get('stage', 'Unknown')
        
        # Try to get pipeline execution status
        status = 'Succeeded'
        try:
            if pipeline_name != 'Unknown' and execution_id != 'Unknown':
                response = codepipeline.get_pipeline_execution(
                    pipelineName=pipeline_name,
                    pipelineExecutionId=execution_id
                )
                status = response.get('pipelineExecution', {}).get('status', 'Succeeded')
        except Exception as e:
            print(f"Could not get pipeline status: {str(e)}")
            status = 'Unknown'
        
        # Prepare message
        message = f"""
Pipeline: {pipeline_name}
Stage: {stage_name}
Execution ID: {execution_id}
Status: {status}

Pipeline execution has reached the notification stage.
        """.strip()
        
        # Publish to SNS
        sns_topic_arn = os.environ.get('SNS_TOPIC_ARN')
        if sns_topic_arn:
            sns.publish(
                TopicArn=sns_topic_arn,
                Subject=f'Pipeline Notification: {pipeline_name}',
                Message=message
            )
            print(f"Notification sent to SNS topic: {sns_topic_arn}")
        else:
            print("SNS_TOPIC_ARN not set in environment variables")
        
        # Signal success to CodePipeline
        codepipeline.put_job_success_result(jobId=job_id)
        
        return {
            'statusCode': 200,
            'body': json.dumps('Notification sent successfully')
        }
    except Exception as e:
        print(f"Error: {str(e)}")
        # Signal failure to CodePipeline
        try:
            codepipeline.put_job_failure_result(
                jobId=job_id,
                failureDetails={
                    'type': 'JobFailed',
                    'message': str(e)
                }
            )
        except:
            pass
        return {
            'statusCode': 500,
            'body': json.dumps(f'Error: {str(e)}')
        }
    PYTHON
    filename = "index.py"
  }
}

# Allow CodePipeline to invoke Lambda
resource "aws_lambda_permission" "codepipeline_invoke" {
  statement_id  = "AllowExecutionFromCodePipeline"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.pipeline_notifier.function_name
  principal     = "codepipeline.amazonaws.com"
  source_arn    = "arn:aws:codepipeline:${var.aws_region}:${data.aws_caller_identity.current.account_id}:*"
}

