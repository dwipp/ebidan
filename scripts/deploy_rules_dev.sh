#!/bin/bash
set -e

firebase use ebidan-dev && firebase deploy --only firestore:rules
