# Pipeline ARNs
output "infra_pipeline_arn" {
  description = "ARN of the infrastructure pipeline"
  value       = aws_codepipeline.infra_pipeline.arn
}

output "infra_pipeline_name" {
  description = "Name of the infrastructure pipeline"
  value       = aws_codepipeline.infra_pipeline.name
}

output "frontend_pipeline_arn" {
  description = "ARN of the frontend pipeline"
  value       = aws_codepipeline.frontend_pipeline.arn
}

output "frontend_pipeline_name" {
  description = "Name of the frontend pipeline"
  value       = aws_codepipeline.frontend_pipeline.name
}

output "backend_pipeline_arn" {
  description = "ARN of the backend pipeline"
  value       = aws_codepipeline.backend_pipeline.arn
}

output "backend_pipeline_name" {
  description = "Name of the backend pipeline"
  value       = aws_codepipeline.backend_pipeline.name
}

# SNS Topic
output "sns_topic_arn" {
  description = "ARN of the SNS topic for pipeline notifications"
  value       = aws_sns_topic.pipeline_notifications.arn
}

output "sns_topic_name" {
  description = "Name of the SNS topic for pipeline notifications"
  value       = aws_sns_topic.pipeline_notifications.name
}

# CodeBuild Projects
output "codebuild_projects" {
  description = "Map of CodeBuild project names to ARNs"
  value = {
    infra_build                = aws_codebuild_project.infra_build.arn
    terraform_plan_staging     = aws_codebuild_project.terraform_plan_staging.arn
    terraform_apply_staging    = aws_codebuild_project.terraform_apply_staging.arn
    terraform_plan_production  = aws_codebuild_project.terraform_plan_production.arn
    terraform_apply_production = aws_codebuild_project.terraform_apply_production.arn
    frontend_build             = aws_codebuild_project.frontend_build.arn
    frontend_deploy_staging    = aws_codebuild_project.frontend_deploy_staging.arn
    frontend_deploy_production = aws_codebuild_project.frontend_deploy_production.arn
    backend_build              = aws_codebuild_project.backend_build.arn
    backend_deploy_staging     = aws_codebuild_project.backend_deploy_staging.arn
    backend_deploy_production  = aws_codebuild_project.backend_deploy_production.arn
    health_check               = aws_codebuild_project.health_check.arn
  }
}

# Artifact Store
output "artifact_store_bucket" {
  description = "S3 bucket name for pipeline artifacts"
  value       = aws_s3_bucket.pipeline_artifacts.bucket
}

# Lambda Function
output "lambda_notifier_function_arn" {
  description = "ARN of the Lambda function for pipeline notifications"
  value       = aws_lambda_function.pipeline_notifier.arn
}

output "lambda_notifier_function_name" {
  description = "Name of the Lambda function for pipeline notifications"
  value       = aws_lambda_function.pipeline_notifier.function_name
}

