#if Mesh
    internal import Stanford_PLY

    extension Stanford.PLY {
        internal enum Face {
            case lengths
            case corners
        }
    }
#endif
