#!/bin/bash

#
# Newspaper Article Data Generator - OPTIMIZED VERSION
# Generates 100,000 semi-realistic newspaper articles with repeatable seed
# Output: /data/articles.json
#

set -e

# Configuration
TOTAL_ARTICLES=100000
OUTPUT_FILE="/data/articles.json"
RANDOM_SEED=42
BUFFER_SIZE=1000  # Write every N articles for better performance

# Set random seed for repeatability
RANDOM=$RANDOM_SEED

echo "========================================="
echo "Newspaper Article Data Generator"
echo "========================================="
echo "Total articles to generate: $TOTAL_ARTICLES"
echo "Output file: $OUTPUT_FILE"
echo "Random seed: $RANDOM_SEED"
echo "========================================="
echo ""

# Word lists for generating semi-realistic content
TOPICS=("Economic" "Political" "Technology" "Science" "Health" "Education" "Environmental" "Sports" "Cultural" "International" "Local" "Business" "Social" "Legal" "Medical" "Financial" "Climate" "Digital" "Global" "National" "Regional" "Urban" "Rural" "Industrial" "Agricultural")

VERBS=("Announces" "Reveals" "Discusses" "Challenges" "Transforms" "Addresses" "Explores" "Investigates" "Examines" "Proposes" "Launches" "Introduces" "Implements" "Reviews" "Analyzes" "Presents" "Highlights" "Unveils" "Studies" "Reports" "Discovers" "Establishes" "Develops" "Creates")

SUBJECTS=("Summit" "Conference" "Report" "Study" "Initiative" "Program" "Policy" "Reform" "Strategy" "Development" "Innovation" "Research" "Project" "Campaign" "Movement" "Breakthrough" "Achievement" "Challenge" "Crisis" "Opportunity" "Trend" "Solution" "Framework" "Partnership" "Agreement")

DESCRIPTORS=("Major" "New" "Critical" "Important" "Significant" "Emerging" "Growing" "Controversial" "Innovative" "Historic" "Groundbreaking" "Comprehensive" "Urgent" "Strategic" "Revolutionary" "Complex" "Fundamental" "Essential")

FIRST_NAMES=("James" "Mary" "John" "Patricia" "Robert" "Jennifer" "Michael" "Linda" "William" "Elizabeth" "David" "Barbara" "Richard" "Susan" "Joseph" "Jessica" "Thomas" "Sarah" "Charles" "Karen" "Christopher" "Nancy" "Daniel" "Lisa" "Matthew" "Betty" "Anthony" "Margaret" "Mark" "Sandra" "Donald" "Ashley" "Steven" "Emily" "Paul" "Kimberly" "Andrew" "Donna" "Joshua" "Michelle" "Kenneth" "Carol" "Kevin" "Amanda" "Brian" "Melissa" "George" "Deborah")

LAST_NAMES=("Smith" "Johnson" "Williams" "Brown" "Jones" "Garcia" "Miller" "Davis" "Rodriguez" "Martinez" "Hernandez" "Lopez" "Gonzalez" "Wilson" "Anderson" "Thomas" "Taylor" "Moore" "Jackson" "Martin" "Lee" "Thompson" "White" "Harris" "Sanchez" "Clark" "Ramirez" "Lewis" "Robinson" "Walker" "Young" "Allen" "King" "Wright" "Scott" "Torres" "Nguyen" "Hill" "Flores" "Green" "Adams" "Nelson" "Baker" "Hall" "Rivera" "Campbell" "Mitchell" "Carter")

SENTENCES=("Experts gathered to discuss the implications of recent developments." "The initiative aims to address long-standing challenges in the sector." "Stakeholders have expressed both support and concern about the proposed changes." "Researchers presented findings from a comprehensive multi-year study." "Officials emphasized the importance of collaboration across different sectors." "The announcement comes amid growing public interest in the subject." "Industry leaders highlighted the potential for significant impact." "Community members voiced their opinions during the public consultation period." "The report analyzes trends observed over the past several years." "Policymakers are considering various approaches to implementation." "Data shows a marked increase in activity within this area." "Participants discussed strategies for addressing emerging challenges." "The program has already shown promising results in early trials." "Analysts predict substantial growth in the coming months." "Representatives from multiple organizations contributed to the effort." "The findings underscore the complexity of the situation." "New technologies are enabling innovative solutions to old problems." "Public response has been overwhelmingly positive thus far." "Experts warn that immediate action may be necessary." "The framework provides guidelines for future decision-making.")

# Pre-calculate array lengths for faster access
TOPICS_LEN=${#TOPICS[@]}
VERBS_LEN=${#VERBS[@]}
SUBJECTS_LEN=${#SUBJECTS[@]}
DESCRIPTORS_LEN=${#DESCRIPTORS[@]}
FIRST_NAMES_LEN=${#FIRST_NAMES[@]}
LAST_NAMES_LEN=${#LAST_NAMES[@]}
SENTENCES_LEN=${#SENTENCES[@]}

echo "Starting article generation..."

# Initialize file with opening bracket
printf "[" > "$OUTPUT_FILE"

BUFFER=""
for ((i=1; i<=TOTAL_ARTICLES; i++)); do
  # Generate title components
  descriptor="${DESCRIPTORS[$((RANDOM % DESCRIPTORS_LEN))]}"
  topic="${TOPICS[$((RANDOM % TOPICS_LEN))]}"
  subject="${SUBJECTS[$((RANDOM % SUBJECTS_LEN))]}"
  verb="${VERBS[$((RANDOM % VERBS_LEN))]}"
  subject2="${SUBJECTS[$((RANDOM % SUBJECTS_LEN))]}"
  title="$descriptor $topic $subject $verb $subject2"

  # Generate author
  first_name="${FIRST_NAMES[$((RANDOM % FIRST_NAMES_LEN))]}"
  last_name="${LAST_NAMES[$((RANDOM % LAST_NAMES_LEN))]}"
  author="$first_name $last_name"

  # Generate body (5-8 sentences)
  sentence_count=$((5 + RANDOM % 4))
  body=""
  for ((j=0; j<sentence_count; j++)); do
    body="$body${SENTENCES[$((RANDOM % SENTENCES_LEN))]} "
  done
  body="${body% }"  # Remove trailing space

  # Generate random date
  year=$((2020 + RANDOM % 5))
  month=$((1 + RANDOM % 12))
  day=$((1 + RANDOM % 28))
  hour=$((RANDOM % 24))
  minute=$((RANDOM % 60))

  # Add comma if not first article
  if [ $i -gt 1 ]; then
    BUFFER="${BUFFER},"
  fi

  # Build JSON (no escaping needed - our data has no special chars)
  BUFFER="${BUFFER}
  {\"id\":$i,\"title\":\"$title\",\"body\":\"$body\",\"author\":\"$author\",\"publish_date\":\"$(printf "%04d-%02d-%02dT%02d:%02d:00Z" $year $month $day $hour $minute)\"}"

  # Write buffer to file every BUFFER_SIZE articles
  if [ $((i % BUFFER_SIZE)) -eq 0 ]; then
    printf "%s" "$BUFFER" >> "$OUTPUT_FILE"
    BUFFER=""
    echo "Generated $i / $TOTAL_ARTICLES articles ($(( i * 100 / TOTAL_ARTICLES ))%)"
  fi
done

# Write any remaining buffered content
if [ -n "$BUFFER" ]; then
  printf "%s" "$BUFFER" >> "$OUTPUT_FILE"
fi

# Close JSON array
printf "\n]" >> "$OUTPUT_FILE"

echo ""
echo "========================================="
echo "Data generation complete!"
echo "Total articles generated: $TOTAL_ARTICLES"
echo "Output file: $OUTPUT_FILE"
FILE_SIZE=$(du -h "$OUTPUT_FILE" | cut -f1)
echo "File size: $FILE_SIZE"
echo "========================================="
