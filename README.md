# PaperX 🗂️ - Research Paper NFTs for Authorship Verification

A decentralized platform for research paper NFT minting and authorship verification built on the Stacks blockchain using Clarity smart contracts. PaperX ensures transparent, immutable, and verifiable academic paper ownership while preventing plagiarism and establishing clear provenance.

## 🎯 Overview

PaperX revolutionizes academic publishing by creating NFTs for research papers, establishing permanent authorship records, and enabling peer verification. The system provides researchers with cryptographic proof of their work while maintaining academic integrity through decentralized verification mechanisms.

## ✨ Key Features

### 📄 Paper NFT Management
- **Paper Minting**: Create unique NFTs for research papers with metadata
- **Authorship Verification**: Cryptographic proof of original authorship
- **Co-author Management**: Support for multiple authors per paper
- **Version Control**: Track paper revisions and updates

### 🔐 Verification System
- **Peer Review**: Decentralized verification by qualified reviewers
- **Citation Tracking**: Immutable record of paper citations and references
- **Plagiarism Protection**: Prevent duplicate submissions through hash verification
- **Academic Reputation**: Build verifiable academic reputation scores

### 🏛️ Academic Registry
- **Institution Integration**: Link papers to academic institutions
- **Journal Publication**: Track publication status and journal affiliations
- **Research Categories**: Organize papers by academic disciplines
- **Access Control**: Manage paper visibility and access permissions

## 🏗️ System Architecture

The system consists of two main smart contracts:

### 1. Paper Registry Core (`paper-registry.clar`)
- Manages paper NFT creation and metadata
- Handles authorship verification and co-author management
- Implements access control and ownership transfer
- Tracks paper versions and updates

### 2. Verification System (`verification-system.clar`)
- Peer review and verification workflows
- Citation and reference tracking
- Academic reputation scoring
- Plagiarism detection through content hashing

## 📊 NFT Structure

Each research paper NFT contains:
- Unique paper identifier and title
- Author(s) information and signatures
- Abstract and keywords
- Content hash for integrity verification
- Publication metadata (journal, date, DOI)
- Peer review status and scores
- Citation count and references

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing
- Git for version control

### Installation

```bash
git clone https://github.com/daksonisrael-hub/paperx.git
cd paperx
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy to testnet
clarinet deploy --testnet
```

## 🔧 Core Functions

### Paper Management
- `mint-paper`: Create a new research paper NFT
- `add-co-author`: Add additional authors to a paper
- `update-paper-metadata`: Update paper information
- `transfer-paper`: Transfer paper ownership

### Verification Functions
- `submit-for-review`: Submit paper for peer review
- `verify-paper`: Peer verification by qualified reviewers
- `cite-paper`: Record paper citations
- `flag-plagiarism`: Report potential plagiarism

### Query Functions
- `get-paper-info`: Retrieve paper details and metadata
- `get-author-papers`: List papers by specific author
- `get-verification-status`: Check paper verification status
- `get-citation-count`: Get paper citation statistics

## 🛡️ Security Features

- **Hash Verification**: Content integrity through cryptographic hashing
- **Digital Signatures**: Author verification through digital signatures
- **Access Control**: Role-based permissions for different operations
- **Immutable Records**: Permanent storage of authorship and verification data

## 🌍 Use Cases

- **Academic Publishing**: Establish clear paper ownership and provenance
- **Peer Review**: Decentralized and transparent review processes
- **Plagiarism Prevention**: Detect and prevent duplicate submissions
- **Career Verification**: Build verifiable academic portfolios
- **Research Collaboration**: Manage multi-author publications
- **Journal Integration**: Connect with academic journals and publishers

## 📈 Benefits

- **Ownership Proof**: Immutable evidence of original authorship
- **Transparency**: Open and verifiable peer review processes
- **Global Access**: Decentralized system accessible worldwide
- **Cost Reduction**: Lower publishing and verification costs
- **Academic Integrity**: Enhanced protection against plagiarism
- **Career Building**: Verifiable academic reputation system

## 🔮 Future Enhancements

- Integration with major academic databases (PubMed, arXiv, etc.)
- AI-powered plagiarism detection algorithms
- Automated citation extraction and verification
- Integration with ORCID and other academic identity systems
- Token rewards for peer reviewers and verifiers
- Cross-chain compatibility with other blockchain networks

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🤝 Contributing

We welcome contributions from the academic and blockchain communities. Please read our [Contributing Guidelines](CONTRIBUTING.md) for details on our code of conduct and the process for submitting pull requests.

## 📞 Support

For support, questions, or collaboration opportunities:
- Open an issue on GitHub
- Join our Discord community
- Contact the development team

---

**Built with ❤️ for the global academic community**

*Empowering researchers with blockchain-verified authorship and transparent peer review*
