using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class GameFlow : MonoBehaviour
{



    void Start()
    {

        
  
    }

    // Update is called once per frame
    void Update()
    {
        AstarPath.active.Scan();
    }
}
