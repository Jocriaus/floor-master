using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class EnemySpawn : MonoBehaviour
{
    public GameObject[] objects;
    
    void Start()
    {

        int randomnum = Random.Range(0, objects.Length);
        Instantiate(objects[randomnum], transform.position, Quaternion.identity);
    }
}
