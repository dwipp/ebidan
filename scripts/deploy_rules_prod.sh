#!/bin/bash
set -e

firebase use ebidan-prod && firebase deploy --only firestore:rules
