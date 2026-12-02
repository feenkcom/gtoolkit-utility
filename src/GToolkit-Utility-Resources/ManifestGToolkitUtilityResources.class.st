Class {
	#name : #ManifestGToolkitUtilityResources,
	#superclass : #PackageManifest,
	#category : #'GToolkit-Utility-Resources-Manifest'
}

{ #category : #asserting }
ManifestGToolkitUtilityResources class >> mustNotDependOn [
	^ { 
		'AST-Core'.
		'Bloc'.
		'Brick'.
		'Iceberg-Libgit'.
	}
]

{ #category : #asserting }
ManifestGToolkitUtilityResources class >> mustOnlyDependOn [
	^ {
		'Collections-Sequenceable'.
		'FileSystem-Core'.
		'FileSystem-Path'.
		'Kernel'.
		'System-Platforms'}
]

{ #category : #asserting }
ManifestGToolkitUtilityResources class >> shouldDependOn [
	^ {}
]
