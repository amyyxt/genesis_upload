# ==============================
# Generate AWS CLI Commands for Short-Read Data Upload - Part 2
# ==============================

# !!! SUPER DUPER IMPORTANT NOTE: 
# To prevent overloading the system, control concurrency of jobs run on the 
# computing cluster (E3).
# BCH RC has plans to set up a dedicated transfer node for large file transfers 
# to/from E3, but that has not yet been set up as of 2026-04-29.
# For now, you can do that by running the BASH script (output of this script) 
# using the following command on E3:
#     nohup parallel -j 10 < {FILENAME_OF_THE_OUTPUT_FROM_THIS_SCRIPT} &

# Last Updated: 2026-09-23AT
# Written: Source code sometime 2024 by AT, Improved sometime 2025 by EG.

# ---------------------------
# Libraries
# ---------------------------
library(dplyr)
library(readr)

# ---------------------------
# IMPORTANT: The IAM_USER_NAME_BATCH value changes with every upload.
# Enter the new unique upload key here.
# ---------------------------
IAM_USER_NAME_BATCH <- "PLACEHOLDER"
# PASSWORD <- "PLACEHOLDER"
ACCESS_KEY_ID <- "PLACEHOLDER"
SECRECT_ACCESS_KEY <- "PLACEHOLDER"

# ---------------------------
# Constants and File Paths (consistent with Part 1)
# ---------------------------
FILEPATH_WD <- "/Users/amy/Downloads/HSEQ/Genesis Upload"

# Input file path (from Part 1)
FILEPATH_DF_DATA_TO_UL <- paste0(FILEPATH_WD, "/metadata/202609/df_data_to_ul_short_read_202609.csv")

# Output file path for AWS CLI commands
FILEPATH_OUT_CMD_AWS_CLI <- paste0(FILEPATH_WD, "/seq_data/202609_cmd_aws_cli.sh")

# ---------------------------
# Define the AWS CLI command generation function
# now that we have the IAM_USER_NAME_BATCH value.
# ---------------------------
pattern_cmd_aws_cli_cp <- function(filepath_e3_file) {
  cmd_aws_cli_cp <- paste0(
    "nohup /bin/aws s3 cp ",
    filepath_e3_file,
    " s3://tgp-upload/",
    IAM_USER_NAME_BATCH,
    "/ &"
  )
  return(cmd_aws_cli_cp)
}

# ---------------------------
# Set working directory
# ---------------------------
setwd(FILEPATH_WD)

# ---------------------------
# Load the saved short-read data with filepaths (from Part 1)
# ---------------------------
df_data_to_ul <- read_csv(FILEPATH_DF_DATA_TO_UL)

# ---------------------------
# Generate the AWS CLI command for each file and add it to the data frame.
# ---------------------------
df_data_to_ul_cmds <- df_data_to_ul %>%
  mutate(
    `cmd_aws_cli_cp_cram` = pattern_cmd_aws_cli_cp(`filepath_e3_cram`)
  )

# ---------------------------
# Write out the AWS CLI commands to the appropriate file.
# ---------------------------
write.table(
  df_data_to_ul_cmds$cmd_aws_cli_cp_cram,
  FILEPATH_OUT_CMD_AWS_CLI,
  row.names = FALSE,
  col.names = FALSE,
  quote = FALSE
)
current_content <- readLines(FILEPATH_OUT_CMD_AWS_CLI)

update_aws_credentials <- sprintf(
  paste0("aws configure set aws_access_key_id %s\n",
    "aws configure set aws_secret_access_key %s\n"),
  ACCESS_KEY_ID,
  SECRECT_ACCESS_KEY
)
writeLines(c(update_aws_credentials, current_content), FILEPATH_OUT_CMD_AWS_CLI)

# ---------------------------
# Set execute permission for the AWS CLI command file.
# ---------------------------

# ---------------------------
# Optional: Display summary information
# ---------------------------
filename_out_cmd_aws_cli <- sub(".*/(.*\\.sh$)", "\\1", FILEPATH_OUT_CMD_AWS_CLI)
cmd_chmod_aws_cli_cp <- paste0("chmod 750 ", filename_out_cmd_aws_cli)

cat("AWS CLI commands generated successfully!\n")
cat("Number of files to upload:", nrow(df_data_to_ul_cmds), "\n")
cat("Output file:", FILEPATH_OUT_CMD_AWS_CLI, "\n")
cat("IAM User:", IAM_USER_NAME_BATCH, "\n")
cat("Access Key ID:", ACCESS_KEY_ID, "\n")
cat("Secret Access Key:", SECRECT_ACCESS_KEY, "\n")
cat("Please\n",
  "1) move the Output file to E3, \n",
  "2) cd into appropriate working directory, and \n",
  "3) run the following commands:\n")
cat("\t", cmd_chmod_aws_cli_cp, "\n")
cat("\t", "nohup parallel -j 15 < ", filename_out_cmd_aws_cli, " &\n")
cat("\nIf you get an error message about an AWS config file (error message may be in nohup file), update the access key ID and secret access key values in the AWS config file specified by the filepath in the error message.")


